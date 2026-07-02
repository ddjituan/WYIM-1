#include "toast_window.h"

#include <shellapi.h>
#include <gdiplus.h>
#include <urlmon.h>
#pragma comment(lib, "Urlmon.lib")
#include <thread>
using namespace Gdiplus;
#include <windowsx.h>

static RECT GetDefaultWorkArea() {
  RECT rc{};
  SystemParametersInfoW(SPI_GETWORKAREA, 0, &rc, 0);
  return rc;
}

static HWND FindToastOwnerWindow() {
  struct FindWindowState {
    DWORD process_id;
    HWND result = nullptr;
  } state{GetCurrentProcessId(), nullptr};

  EnumWindows(
      [](HWND hwnd, LPARAM lParam) -> BOOL {
        auto* state = reinterpret_cast<FindWindowState*>(lParam);
        if (!state || state->result) return FALSE;

        DWORD window_process_id = 0;
        GetWindowThreadProcessId(hwnd, &window_process_id);
        if (window_process_id != state->process_id) return TRUE;
        if (!IsWindowVisible(hwnd)) return TRUE;
        if (GetWindow(hwnd, GW_OWNER) != nullptr) return TRUE;

        wchar_t class_name[128]{};
        GetClassNameW(hwnd, class_name, 128);
        if (wcscmp(class_name, L"NativeToastWindow") == 0) return TRUE;

        state->result = hwnd;
        return FALSE;
      },
      reinterpret_cast<LPARAM>(&state));

  return state.result;
}

static RECT GetWorkAreaForWindow(HWND hWnd) {
  HWND anchor = GetWindow(hWnd, GW_OWNER);
  if (!anchor || !IsWindow(anchor)) {
    anchor = hWnd;
  }

  if (anchor && IsWindow(anchor)) {
    MONITORINFO monitor_info{};
    monitor_info.cbSize = sizeof(monitor_info);
    HMONITOR monitor = MonitorFromWindow(anchor, MONITOR_DEFAULTTONEAREST);
    if (monitor && GetMonitorInfoW(monitor, &monitor_info)) {
      return monitor_info.rcWork;
    }
  }

  return GetDefaultWorkArea();
}

static HFONT CreateDefaultFont(int height) {
  LOGFONTW lf{};
  lf.lfHeight = height;
  lf.lfWeight = FW_NORMAL;
  wcscpy_s(lf.lfFaceName, L"Segoe UI");
  return CreateFontIndirectW(&lf);
}

static HFONT CreateFontWithWeight(int height, int weight) {
  LOGFONTW lf{};
  lf.lfHeight = height;
  lf.lfWeight = weight;
  wcscpy_s(lf.lfFaceName, L"Segoe UI");
  return CreateFontIndirectW(&lf);
}

std::wstring ToastWindow::Utf8ToWide(const std::string& s) {
  if (s.empty()) return L"";
  int len = MultiByteToWideChar(CP_UTF8, 0, s.c_str(), (int)s.size(), nullptr, 0);
  std::wstring out;
  out.resize(len);
  MultiByteToWideChar(CP_UTF8, 0, s.c_str(), (int)s.size(), out.data(), len);
  return out;
}

void ToastWindow::Initialize(flutter::BinaryMessenger* messenger) {
  if (!s_channel_) {
    s_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
        messenger, "app.native_toast", &flutter::StandardMethodCodec::GetInstance());
  }
  if (!s_gdiplus_token_) {
    GdiplusStartupInput si;
    GdiplusStartup(&s_gdiplus_token_, &si, nullptr);
  }
}

ATOM ToastWindow::RegisterWndClass(HINSTANCE hInstance) {
  static ATOM s_atom = 0;
  if (s_atom) return s_atom;

  WNDCLASSEXW wcex{};
  wcex.cbSize = sizeof(WNDCLASSEX);
  wcex.style = CS_HREDRAW | CS_VREDRAW;
  wcex.lpfnWndProc = ToastWindow::WndProc;
  wcex.cbClsExtra = 0;
  wcex.cbWndExtra = sizeof(InstanceData*);
  wcex.hInstance = hInstance;
  wcex.hIcon = nullptr;
  wcex.hCursor = LoadCursorW(nullptr, IDC_ARROW);
  wcex.hbrBackground = (HBRUSH)GetStockObject(NULL_BRUSH);
  wcex.lpszMenuName = nullptr;
  wcex.lpszClassName = L"NativeToastWindow";
  wcex.hIconSm = nullptr;
  s_atom = RegisterClassExW(&wcex);
  return s_atom;
}

void ToastWindow::Show(const ToastPayload& payload) {
  if (!s_hinst_) s_hinst_ = GetModuleHandleW(nullptr);
  RegisterWndClass(s_hinst_);
  const size_t kMaxToasts = 5;
  if (s_windows_.size() >= kMaxToasts) {
    HWND oldest = s_windows_.front();
    if (IsWindow(oldest)) {
      DestroyWindow(oldest);
    } else {
      s_windows_.erase(s_windows_.begin());
    }
  }

  const int width = 380;
  const int height = 96;

  DWORD exStyle = WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE | WS_EX_LAYERED;
  DWORD style = WS_POPUP;
  HWND owner = FindToastOwnerWindow();

  HWND hWnd = CreateWindowExW(exStyle, L"NativeToastWindow", L"",
                              style, CW_USEDEFAULT, CW_USEDEFAULT, width, height,
                              owner, nullptr, s_hinst_, nullptr);
  if (!hWnd) return;

  auto data = std::make_shared<InstanceData>();
  data->payload = payload;
  auto* dataHolder = new std::shared_ptr<InstanceData>(data);
  SetWindowLongPtrW(hWnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(dataHolder));

  HRGN rgn = CreateRoundRectRgn(0, 0, width, height, 6, 6);
  SetWindowRgn(hWnd, rgn, FALSE);

  BYTE alpha = 255;
  SetLayeredWindowAttributes(hWnd, 0, alpha, LWA_ALPHA);

  s_windows_.push_back(hWnd);
  PositionAndShow(hWnd);

  if (!payload.avatar_url.empty()) {
    std::thread([hWnd, data]() {
      if (!data || !data->alive.load()) return;

      auto starts_with = [](const std::wstring& s, const wchar_t* pfx) -> bool {
        return s.rfind(pfx, 0) == 0;
      };

      std::wstring localPath;
      const std::wstring& src = data->payload.avatar_url;
      if (starts_with(src, L"http://") || starts_with(src, L"https://")) {
        wchar_t tmpPath[MAX_PATH]; GetTempPathW(MAX_PATH, tmpPath);
        wchar_t tmpFile[MAX_PATH]; GetTempFileNameW(tmpPath, L"avt", 0, tmpFile);
        HRESULT hr = URLDownloadToFileW(nullptr, src.c_str(), tmpFile, 0, nullptr);
        if (SUCCEEDED(hr)) {
          std::lock_guard<std::mutex> lock(data->mutex);
          if (!data->alive.load()) {
            DeleteFileW(tmpFile);
            return;
          }
          data->temp_path = tmpFile;
          localPath = tmpFile;
        }
      } else if (starts_with(src, L"file:///")) {
        std::wstring p = src.substr(8);
        for (auto& ch : p) if (ch == L'/') ch = L'\\';
        localPath = p;
      } else {
        localPath = src;
      }

      if (!localPath.empty()) {
        std::shared_ptr<Bitmap> bmp(new Bitmap(localPath.c_str()));
        if (bmp && bmp->GetLastStatus() == Ok) {
          std::lock_guard<std::mutex> lock(data->mutex);
          if (!data->alive.load()) {
            return;
          }
          data->avatar_bitmap = bmp;
          InvalidateRect(hWnd, nullptr, FALSE);
        }
      }
    }).detach();
  }
}

void ToastWindow::PositionAndShow(HWND hWnd) {
  RECT wa = GetWorkAreaForWindow(hWnd);
  const int margin = 16;
  const int gap = 8;

  int index = 0;
  for (size_t i = 0; i < s_windows_.size(); ++i) {
    if (s_windows_[i] == hWnd) { index = (int)i; break; }
  }

  RECT rc{}; GetWindowRect(hWnd, &rc);
  int width = rc.right - rc.left; if (width <= 0) width = 340;
  int height = rc.bottom - rc.top; if (height <= 0) height = 120;

  int x = wa.right - width - margin;
  int y = wa.bottom - height - margin - index * (height + gap);

  SetWindowPos(hWnd, HWND_TOPMOST, x, y, width, height,
               SWP_NOACTIVATE | SWP_SHOWWINDOW);
  ShowWindow(hWnd, SW_SHOWNOACTIVATE);
  UpdateWindow(hWnd);

  auto* dataHolder = reinterpret_cast<std::shared_ptr<InstanceData>*>(GetWindowLongPtrW(hWnd, GWLP_USERDATA));
  int duration = dataHolder && *dataHolder ? (*dataHolder)->payload.duration_ms : 5000;
  SetTimer(hWnd, 1, duration, nullptr);
}

void ToastWindow::ReflowAll() {
  for (auto h : s_windows_) {
    if (IsWindow(h)) PositionAndShow(h);
  }
}

void ToastWindow::NotifyClick(const ToastPayload& payload) {
  if (!s_channel_) return;
  flutter::EncodableMap map;
  if (!payload.user_id.empty()) map[flutter::EncodableValue("userID")] = flutter::EncodableValue(payload.user_id);
  if (!payload.group_id.empty()) map[flutter::EncodableValue("groupID")] = flutter::EncodableValue(payload.group_id);
  s_channel_->InvokeMethod("onClick", std::make_unique<flutter::EncodableValue>(map));
}

LRESULT CALLBACK ToastWindow::WndProc(HWND hWnd, UINT message, WPARAM wParam, LPARAM lParam) {
  switch (message) {
    case WM_NCHITTEST: {
      LRESULT hit = DefWindowProcW(hWnd, message, wParam, lParam);
      if (hit == HTCLIENT) return HTCLIENT;
      return hit;
    }
    case WM_LBUTTONUP: {
      POINT pt{ GET_X_LPARAM(lParam), GET_Y_LPARAM(lParam) };
      RECT rc; GetClientRect(hWnd, &rc);
      const int closeSize = 18;
      const int closeMargin = 8;
      RECT closeRc{ rc.right - closeMargin - closeSize, closeMargin,
                    rc.right - closeMargin, closeMargin + closeSize };
      if (PtInRect(&closeRc, pt)) {
        PostMessageW(hWnd, WM_CLOSE, 0, 0);
        return 0;
      }
      auto* dataHolder = reinterpret_cast<std::shared_ptr<InstanceData>*>(GetWindowLongPtrW(hWnd, GWLP_USERDATA));
      if (dataHolder && *dataHolder) {
        NotifyClick((*dataHolder)->payload);
      }
      PostMessageW(hWnd, WM_CLOSE, 0, 0);
      return 0;
    }
    case WM_TIMER: {
      if (wParam == 1) {
        KillTimer(hWnd, 1);
        PostMessageW(hWnd, WM_CLOSE, 0, 0);
      }
      return 0;
    }
    case WM_PAINT: {
      PAINTSTRUCT ps; HDC hdc = BeginPaint(hWnd, &ps);
      RECT rc; GetClientRect(hWnd, &rc);
      auto* dataHolder = reinterpret_cast<std::shared_ptr<InstanceData>*>(GetWindowLongPtrW(hWnd, GWLP_USERDATA));
      auto data = dataHolder ? *dataHolder : std::shared_ptr<InstanceData>();
      bool isDark = data ? data->payload.is_dark : true;
      COLORREF bg = isDark ? RGB(30,36,44) : RGB(255,255,255);
      COLORREF border = isDark ? RGB(60,70,80) : RGB(225,228,232);
      COLORREF titleClr = isDark ? RGB(255,255,255) : RGB(33,37,41);
      COLORREF subClr = isDark ? RGB(230,230,230) : RGB(0,0,0);
      COLORREF closeClr = isDark ? RGB(180,186,190) : RGB(180,186,190);

      HBRUSH back = CreateSolidBrush(bg);
      FillRect(hdc, &rc, back);
      DeleteObject(back);

      SetBkMode(hdc, TRANSPARENT);

      HPEN bpen = CreatePen(PS_SOLID, 1, border);
      HGDIOBJ oldPenB = SelectObject(hdc, bpen);
      HGDIOBJ oldBrush = SelectObject(hdc, GetStockObject(NULL_BRUSH));
      RoundRect(hdc, rc.left, rc.top, rc.right, rc.bottom, 6, 6);
      SelectObject(hdc, oldBrush);
      SelectObject(hdc, oldPenB);
      DeleteObject(bpen);

      const int marginX = 16;
      const int vMargin = 14;
      int cardH = rc.bottom - rc.top;
      int avatarSize = cardH - 2 * vMargin;
      if (avatarSize < 40) avatarSize = 40;
      const int marginTop = vMargin;
      RECT avatarRc{ marginX, marginTop, marginX + avatarSize, marginTop + avatarSize };
      std::shared_ptr<Bitmap> avatarBmp;
      if (data) {
        std::lock_guard<std::mutex> lock(data->mutex);
        if (data->alive.load()) avatarBmp = data->avatar_bitmap;
      }
      if (avatarBmp) {
        Graphics g(hdc);
        g.SetSmoothingMode(SmoothingModeHighQuality);
        GraphicsPath path;
        path.AddEllipse(avatarRc.left, avatarRc.top, avatarSize, avatarSize);
        Region clip(&path);
        g.SetClip(&clip, CombineModeReplace);

          const UINT srcWidth = avatarBmp->GetWidth();
          const UINT srcHeight = avatarBmp->GetHeight();
        if (srcWidth > 0 && srcHeight > 0) {
          const UINT cropSize = srcWidth < srcHeight ? srcWidth : srcHeight;
          const UINT offsetX = (srcWidth - cropSize) / 2;
          const UINT offsetY = (srcHeight - cropSize) / 2;
          Rect destRect(avatarRc.left, avatarRc.top, avatarSize, avatarSize);
          g.DrawImage(
            avatarBmp.get(),
              destRect,
              static_cast<INT>(offsetX),
              static_cast<INT>(offsetY),
              static_cast<INT>(cropSize),
              static_cast<INT>(cropSize),
              UnitPixel);
        }

        g.ResetClip();
      } else {
        static const ARGB palette[7][2] = {
          {0xFF97D163, 0xFF46B841},
          {0xFFFF8360, 0xFFD55145},
          {0xFFFD88AA, 0xFFDC5878},
          {0xFFFCB759, 0xFFF68338},
          {0xFF59ACF2, 0xFF428CD0},
          {0xFF5AC8E2, 0xFF319ED8},
          {0xFFB393F4, 0xFF6C60DC},
        };
        auto pickIndexFromId = [](const std::wstring& id) -> int {
          if (id.empty()) return 0;
          wchar_t c = id.back();
          if (c >= L'0' && c <= L'9') return (c - L'0') % 7;
          if (c >= L'a' && c <= L'z') c = c - L'a' + L'A';
          return ((int)c) % 7;
        };
        int idx = 0;
        if (data) {
          if (!data->payload.group_id.empty()) idx = pickIndexFromId(Utf8ToWide(data->payload.group_id));
          else if (!data->payload.user_id.empty()) idx = pickIndexFromId(Utf8ToWide(data->payload.user_id));
        }

        wchar_t firstChar = L'A';
        if (data && !data->payload.title.empty()) {
          const std::wstring& name = data->payload.title;
          size_t pos = name.find_first_not_of(L" \t\r\n");
          wchar_t c = (pos != std::wstring::npos) ? name[pos] : L'A';
          if (c >= L'a' && c <= L'z') c = c - L'a' + L'A';
          firstChar = c;
        }

        Color c1(palette[idx][0]);
        Color c2(palette[idx][1]);
        Graphics g(hdc);
        g.SetSmoothingMode(SmoothingModeHighQuality);
        g.SetCompositingQuality(CompositingQualityHighQuality);
        g.SetPixelOffsetMode(PixelOffsetModeHighQuality);
        LinearGradientBrush brush(Point(0, avatarRc.top), Point(0, avatarRc.bottom), c1, c2);
        g.FillEllipse(&brush, avatarRc.left, avatarRc.top, avatarSize, avatarSize);

        FontFamily ff(L"Segoe UI");
        REAL fontPx = (REAL)avatarSize - 18.0f;
        if (fontPx < 14.0f) fontPx = 14.0f;
        if (fontPx > 33.0f) fontPx = 33.0f;
        Font font(&ff, fontPx, FontStyleBold, UnitPixel);
        SolidBrush textBrush(Color(255, 255, 255, 255));
        StringFormat fmt; fmt.SetAlignment(StringAlignmentCenter); fmt.SetLineAlignment(StringAlignmentCenter);
        RectF textRect((REAL)avatarRc.left, (REAL)avatarRc.top, (REAL)avatarSize, (REAL)avatarSize);
        std::wstring s(1, firstChar);
        g.SetTextRenderingHint(TextRenderingHintClearTypeGridFit);
        g.DrawString(s.c_str(), (INT)s.size(), &font, textRect, &fmt, &textBrush);
      }

      const int closeSize = 16;
      const int closeMargin = 12;
      RECT closeRc{ rc.right - closeMargin - closeSize, closeMargin,
                    rc.right - closeMargin, closeMargin + closeSize };
      HPEN pen = CreatePen(PS_SOLID, 1, closeClr);
      HGDIOBJ oldPen = SelectObject(hdc, pen);
      MoveToEx(hdc, closeRc.left+4, closeRc.top+4, nullptr);
      LineTo(hdc, closeRc.right-4, closeRc.bottom-4);
      MoveToEx(hdc, closeRc.right-4, closeRc.top+4, nullptr);
      LineTo(hdc, closeRc.left+4, closeRc.bottom-4);
      SelectObject(hdc, oldPen);
      DeleteObject(pen);

      HFONT titleFont = CreateFontWithWeight(22, FW_BOLD);
      HFONT old = (HFONT)SelectObject(hdc, titleFont);
      SetTextColor(hdc, titleClr);
      int titleTop = marginTop;
      RECT titleRc{avatarRc.right + 12, titleTop, closeRc.left - 8, titleTop + 28};
      std::wstring title = data ? data->payload.title : L"";
      DrawTextW(hdc, title.c_str(), (int)title.size(), &titleRc, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
      SelectObject(hdc, old);
      DeleteObject(titleFont);

      HFONT textFont = CreateDefaultFont(22);
      old = (HFONT)SelectObject(hdc, textFont);
      SetTextColor(hdc, subClr);
      int bodyTop = titleTop + 26;
      RECT textRc{avatarRc.right + 12, bodyTop, closeRc.left - 8, rc.bottom - vMargin};
      std::wstring text = data ? data->payload.text : L"";
      DrawTextW(hdc, text.c_str(), (int)text.size(), &textRc, DT_LEFT | DT_SINGLELINE | DT_END_ELLIPSIS);
      SelectObject(hdc, old);
      DeleteObject(textFont);

      EndPaint(hWnd, &ps);
      return 0;
    }
    case WM_DESTROY: {
      for (auto it = s_windows_.begin(); it != s_windows_.end(); ++it) {
        if (*it == hWnd) {
          s_windows_.erase(it);
          break;
        }
      }
      auto* dataHolder = reinterpret_cast<std::shared_ptr<InstanceData>*>(GetWindowLongPtrW(hWnd, GWLP_USERDATA));
      if (dataHolder && *dataHolder) {
        auto data = *dataHolder;
        {
          std::lock_guard<std::mutex> lock(data->mutex);
          data->alive.store(false);
          data->avatar_bitmap.reset();
          if (!data->temp_path.empty()) {
            DeleteFileW(data->temp_path.c_str());
            data->temp_path.clear();
          }
        }
      }
      SetWindowLongPtrW(hWnd, GWLP_USERDATA, 0);
      delete dataHolder;
      ReflowAll();
      return 0;
    }
  }
  return DefWindowProcW(hWnd, message, wParam, lParam);
}
