#ifndef EGL_VENDOR_H_
#define EGL_VENDOR_H_

// Keeps NVIDIA's graphics driver out of the app on a computer that has no
// NVIDIA card. Call it before anything draws.
//
// Some distributions install that driver on every computer, and EGL loads each
// driver that is installed just to ask whether it can help. It answers no, but
// stays in memory: 38 MB for a window that never uses it.
void skip_unused_nvidia_egl();

#endif  // EGL_VENDOR_H_
