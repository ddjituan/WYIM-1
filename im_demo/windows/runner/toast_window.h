#pragma once
#include <windows.h>
#include <string>
#include <vector>
#include <memory>
#include <atomic>
#include <mutex>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

namespace Gdiplus {
class Bitmap;
}

struct ToastPayload {
  std::wstring title;
  std::wstring text;
  std::string user_id;
  std::string group_id;
  int duration_ms = 5000;
  bool is_dark = true;
  std::wstring avatar_url;
};

class ToastWindow {
 public:
  static void Initialize(flutter::BinaryMessenger* messenger);
  static void Show(const ToastPayload& payload);
  static std::wstring Utf8ToWide(const std::string& s);

 private:
  static ATOM RegisterWndClass(HINSTANCE hInstance);
  static LRESULT CALLBACK WndProc(HWND hWnd, UINT message, WPARAM wParam, LPARAM lParam);
  static void PositionAndShow(HWND hWnd);
  static void ReflowAll();
  static void NotifyClick(const ToastPayload& payload);

  struct InstanceData {
    ToastPayload payload;
    std::shared_ptr<Gdiplus::Bitmap> avatar_bitmap;
    std::wstring temp_path;
    std::mutex mutex;
    std::atomic<bool> alive{true};
  };

  static inline std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> s_channel_;
  static inline std::vector<HWND> s_windows_;
  static inline HINSTANCE s_hinst_ = nullptr;
  static inline ULONG_PTR s_gdiplus_token_ = 0;
};
