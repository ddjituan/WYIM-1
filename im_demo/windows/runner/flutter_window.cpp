#include "flutter_window.h"

#include <optional>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"
#include "toast_window.h"

namespace {

constexpr int kMinVisibleOverlapPx = 80;

struct MonitorVisibilityContext {
  RECT window_rect{};
  bool visible = false;
};

BOOL CALLBACK MonitorVisibilityCallback(HMONITOR monitor, HDC, LPRECT,
                                        LPARAM lparam) {
  auto* ctx = reinterpret_cast<MonitorVisibilityContext*>(lparam);
  MONITORINFO mi{};
  mi.cbSize = sizeof(mi);
  if (!GetMonitorInfo(monitor, &mi)) {
    return TRUE;
  }
  RECT overlap{};
  if (IntersectRect(&overlap, &ctx->window_rect, &mi.rcWork)) {
    const int width = overlap.right - overlap.left;
    const int height = overlap.bottom - overlap.top;
    if (width >= kMinVisibleOverlapPx && height >= kMinVisibleOverlapPx) {
      ctx->visible = true;
      return FALSE;
    }
  }
  return TRUE;
}

bool IsWindowVisibleOnAnyMonitor(HWND hwnd, RECT* out_rect) {
  RECT wr{};
  if (!GetWindowRect(hwnd, &wr)) {
    return false;
  }
  if (out_rect) {
    *out_rect = wr;
  }
  MonitorVisibilityContext ctx;
  ctx.window_rect = wr;
  EnumDisplayMonitors(nullptr, nullptr, MonitorVisibilityCallback,
                      reinterpret_cast<LPARAM>(&ctx));
  return ctx.visible;
}

// Physical-pixel check. window_manager + screen_retriever mix logical/physical
// coords on mixed-DPI multi-monitor setups, which can restore the window off
// screen even when Dart thinks the saved rect is visible.
bool EnsureWindowOnScreen(HWND hwnd) {
  if (!hwnd) {
    return false;
  }
  if (IsIconic(hwnd)) {
    ShowWindow(hwnd, SW_RESTORE);
  } else {
    ShowWindow(hwnd, SW_SHOW);
  }

  RECT wr{};
  if (IsWindowVisibleOnAnyMonitor(hwnd, &wr)) {
    return false;
  }

  RECT work{};
  if (!SystemParametersInfo(SPI_GETWORKAREA, 0, &work, 0)) {
    work.left = 0;
    work.top = 0;
    work.right = GetSystemMetrics(SM_CXSCREEN);
    work.bottom = GetSystemMetrics(SM_CYSCREEN);
  }

  int width = wr.right - wr.left;
  int height = wr.bottom - wr.top;
  const int work_w = work.right - work.left;
  const int work_h = work.bottom - work.top;
  if (width < 300 || (work_w > 0 && width > work_w)) {
    width = work_w > 1300 ? 1300 : work_w;
  }
  if (height < 200 || (work_h > 0 && height > work_h)) {
    height = work_h > 820 ? 820 : work_h;
  }
  if (width < 300) {
    width = work_w > 0 ? work_w : 1300;
  }
  if (height < 200) {
    height = work_h > 0 ? work_h : 820;
  }

  const int x = work.left + (work_w - width) / 2;
  const int y = work.top + (work_h - height) / 2;
  SetWindowPos(hwnd, HWND_TOP, x, y, width, height, SWP_SHOWWINDOW);
  return true;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  auto messenger = flutter_controller_->engine()->messenger();
  method_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "app.window/control", &flutter::StandardMethodCodec::GetInstance());

  method_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    const std::string& method = call.method_name();
    if (method == "activateAndFocus") {
      HWND hwnd = this->GetHandle();
      if (hwnd) {
        if (IsIconic(hwnd)) {
          ShowWindow(hwnd, SW_RESTORE);
        } else {
          ShowWindow(hwnd, SW_SHOW);
        }
        SetForegroundWindow(hwnd);
        SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
        SetWindowPos(hwnd, HWND_NOTOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
        HWND content = flutter_controller_ ? flutter_controller_->view()->GetNativeWindow() : nullptr;
        if (content) {
          SetFocus(content);
        } else {
          SetFocus(hwnd);
        }
        result->Success(flutter::EncodableValue(true));
      } else {
        result->Error("no_window", "Window handle is null");
      }
    } else if (method == "ensureOnScreen") {
      HWND hwnd = this->GetHandle();
      if (!hwnd) {
        result->Error("no_window", "Window handle is null");
        return;
      }
      const bool moved = EnsureWindowOnScreen(hwnd);
      result->Success(flutter::EncodableValue(moved));
    } else if (method == "getWindowRect") {
      HWND hwnd = this->GetHandle();
      if (!hwnd) {
        result->Error("no_window", "Window handle is null");
        return;
      }

      RECT rect{};
      if (!::GetWindowRect(hwnd, &rect)) {
        result->Error("get_rect_failed", "GetWindowRect failed");
        return;
      }

      const double left = static_cast<double>(rect.left);
      const double top = static_cast<double>(rect.top);
      const double width = static_cast<double>(rect.right - rect.left);
      const double height = static_cast<double>(rect.bottom - rect.top);

      flutter::EncodableList list;
      list.emplace_back(left);
      list.emplace_back(top);
      list.emplace_back(width);
      list.emplace_back(height);
      result->Success(flutter::EncodableValue(list));
    } else {
      result->NotImplemented();
    }
  });

  ToastWindow::Initialize(messenger);
  native_toast_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "app.native_toast", &flutter::StandardMethodCodec::GetInstance());

  native_toast_channel_->SetMethodCallHandler([&](const auto& call, auto result) {
    const std::string& method = call.method_name();
    if (method == "showToast") {
      const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
      if (!args) {
        result->Error("bad_args", "Expected map arguments");
        return;
      }
      ToastPayload payload{};
      auto it = args->find(flutter::EncodableValue("title"));
      if (it != args->end() && std::holds_alternative<std::string>(it->second)) {
        payload.title = ToastWindow::Utf8ToWide(std::get<std::string>(it->second));
      }
      it = args->find(flutter::EncodableValue("text"));
      if (it != args->end() && std::holds_alternative<std::string>(it->second)) {
        payload.text = ToastWindow::Utf8ToWide(std::get<std::string>(it->second));
      }
      it = args->find(flutter::EncodableValue("userID"));
      if (it != args->end() && std::holds_alternative<std::string>(it->second)) {
        payload.user_id = std::get<std::string>(it->second);
      }
      it = args->find(flutter::EncodableValue("groupID"));
      if (it != args->end() && std::holds_alternative<std::string>(it->second)) {
        payload.group_id = std::get<std::string>(it->second);
      }
      it = args->find(flutter::EncodableValue("avatar"));
      if (it != args->end() && std::holds_alternative<std::string>(it->second)) {
        payload.avatar_url = ToastWindow::Utf8ToWide(std::get<std::string>(it->second));
      }
      it = args->find(flutter::EncodableValue("isDark"));
      if (it != args->end()) {
        if (auto p_bool = std::get_if<bool>(&it->second)) {
          payload.is_dark = *p_bool;
        }
      }
      it = args->find(flutter::EncodableValue("durationMs"));
      if (it != args->end()) {
        if (auto p_int = std::get_if<int32_t>(&it->second)) {
          payload.duration_ms = *p_int;
        } else if (auto p_long = std::get_if<int64_t>(&it->second)) {
          payload.duration_ms = static_cast<int>(*p_long);
        } else if (auto p_double = std::get_if<double>(&it->second)) {
          payload.duration_ms = static_cast<int>(*p_double);
        }
      }
      if (payload.duration_ms <= 0) payload.duration_ms = 5000;

      ToastWindow::Show(payload);
      result->Success();
    } else {
      result->NotImplemented();
    }
  });

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
