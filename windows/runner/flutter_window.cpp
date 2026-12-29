#include "flutter_window.h"

#include <optional>
#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>

#include "flutter/generated_plugin_registrant.h"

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

  activation_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "tawaq/single_instance",
          &flutter::StandardMethodCodec::GetInstance());
  activation_channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        if (call.method_name() == "activate") {
          ActivateMainWindow();
          result->Success();
        } else if (call.method_name() == "completeBootstrap") {
          const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
          const bool* hidden = nullptr;
          if (args != nullptr) {
            auto it = args->find(flutter::EncodableValue("launchHidden"));
            if (it != args->end()) hidden = std::get_if<bool>(&it->second);
          }
          if (hidden == nullptr) {
            result->Error("INVALID_ARGUMENT", "launchHidden must be a bool");
            return;
          }
          if (!bootstrap_complete_) {
            bootstrap_complete_ = true;
            if (*hidden && !pending_activation_) {
              ShowWindow(GetHandle(), SW_HIDE);
            } else {
              ActivateMainWindow();
            }
            pending_activation_ = false;
          }
          result->Success();
        } else {
          result->NotImplemented();
        }
      });

  app_icon_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "tawaq/app_icon",
          &flutter::StandardMethodCodec::GetInstance());
  app_icon_channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        if (call.method_name() != "show") {
          result->NotImplemented();
          return;
        }
        const auto* path = std::get_if<std::string>(call.arguments());
        if (path != nullptr && SetAppIcon(*path)) {
          result->Success();
        } else {
          result->Error("ICON_LOAD_FAILED", "Could not load the app icon");
        }
      });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  activation_channel_ = nullptr;
  app_icon_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();

  if (small_icon_ != nullptr) DestroyIcon(small_icon_);
  if (big_icon_ != nullptr) DestroyIcon(big_icon_);
  small_icon_ = nullptr;
  big_icon_ = nullptr;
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

void FlutterWindow::ActivateMainWindow() {
  if (!bootstrap_complete_) pending_activation_ = true;
  HWND window = GetHandle();
  if (IsIconic(window)) {
    ShowWindow(window, SW_RESTORE);
  } else {
    ShowWindow(window, SW_SHOW);
  }
  SetWindowPos(window, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE);
  SetForegroundWindow(window);
  SetFocus(flutter_controller_->view()->GetNativeWindow());
}

bool FlutterWindow::SetAppIcon(const std::string& path) {
  const int length =
      MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, nullptr, 0);
  if (length <= 0) return false;
  std::wstring file(length, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, file.data(), length);

  // Load the size this display needs. A smaller one would be blurred.
  HWND window = GetHandle();
  const int dpi = static_cast<int>(FlutterDesktopGetDpiForHWND(window));
  const auto load = [&](int size) {
    const int pixels = MulDiv(size, dpi, 96);
    return static_cast<HICON>(LoadImageW(nullptr, file.c_str(), IMAGE_ICON,
                                         pixels, pixels, LR_LOADFROMFILE));
  };
  HICON small_icon = load(16);
  HICON big_icon = load(32);
  if (small_icon == nullptr || big_icon == nullptr) {
    if (small_icon != nullptr) DestroyIcon(small_icon);
    if (big_icon != nullptr) DestroyIcon(big_icon);
    return false;
  }

  SendMessage(window, WM_SETICON, ICON_SMALL,
              reinterpret_cast<LPARAM>(small_icon));
  SendMessage(window, WM_SETICON, ICON_BIG, reinterpret_cast<LPARAM>(big_icon));
  if (small_icon_ != nullptr) DestroyIcon(small_icon_);
  if (big_icon_ != nullptr) DestroyIcon(big_icon_);
  small_icon_ = small_icon;
  big_icon_ = big_icon;
  return true;
}
