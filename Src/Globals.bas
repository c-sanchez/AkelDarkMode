#include once "win/gdiplus.bi"

Using Gdiplus

Dim Shared hMainWndGlobal As HWND = NULL
Dim Shared hInstanceGlobal As HINSTANCE = NULL
Dim Shared lpMainProcData As MY_WNDPROCDATA Ptr = NULL
Dim Shared bDarkModeActive As WINBOOL = FALSE
Dim Shared g_bAmoledTheme As WINBOOL = FALSE

Dim Shared _SetWindowCompositionAttribute As fnSetWindowCompositionAttribute
Dim Shared _AllowDarkModeForWindow As fnAllowDarkModeForWindow
Dim Shared _SetPreferredAppMode As fnSetPreferredAppMode
Dim Shared _FlushMenuThemes As fnFlushMenuThemes
Dim Shared _ImageList_Draw As fnImageList_Draw
Dim Shared _SetWindowTheme As fnSetWindowTheme
Dim Shared _DwmSetWindowAttribute As fnDwmSetWindowAttribute
Dim Shared g_buildNumber As DWORD = 0
Dim Shared g_darkModeSupported As WINBOOL = FALSE
Dim Shared g_hbrDark As HBRUSH = NULL
Dim Shared g_gdiplusToken As ULONG_PTR = 0

Dim Shared hDarkOptionsMenuGlobal As HMENU = NULL
Dim Shared hDarkPluginMenuGlobal As HMENU = NULL

Dim Shared g_clrBg As COLORREF = &h2B2B2B
Dim Shared g_clrBgDeep As COLORREF = &h202020
Dim Shared g_clrBgSurface As COLORREF = &h252525
Dim Shared g_clrTabInactive As COLORREF = &h222222
Dim Shared g_clrBtnBg As COLORREF = &h333333
Dim Shared g_clrBtnHover As COLORREF = &h3D3D3D
Dim Shared g_clrBtnPressed As COLORREF = &h4A4A4A
Dim Shared g_clrMenuHot As COLORREF = &h454545
Dim Shared g_clrBorder As COLORREF = &h4A4A4A
Dim Shared g_clrBorderLight As COLORREF = &h555555
Dim Shared g_clrDivider As COLORREF = &h3D3D3D
Dim Shared g_clrDividerSubtle As COLORREF = &h1A1A1A
Dim Shared g_clrGrid As COLORREF = &h383838
Dim Shared g_clrActiveLine As COLORREF = &h282828
Dim Shared g_clrCheckBgGdip As DWORD = &hFF202020
Dim Shared g_clrCheckHoverGdip As DWORD = &hFF262626
Dim Shared g_clrCheckPressGdip As DWORD = &hFF1A1A1A
Dim Shared g_clrCheckDisGdip As DWORD = &hFF2A2A2A
Dim Shared g_clrCheckBorderGdip As DWORD = &hFF6B6B6B

Dim Shared hTabGlobal As HWND = NULL
Dim Shared lpOldTabProc As WNDPROC = NULL
Dim Shared g_hoverTab As Integer = -1

Dim Shared hStatusGlobal As HWND = NULL
Dim Shared lpOldStatusProc As WNDPROC = NULL

Dim Shared hHookCBT As HHOOK = NULL
Dim Shared hHookDlgEvent As HWINEVENTHOOK = NULL