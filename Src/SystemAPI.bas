Sub GetDarkModeIniPath(ByVal outPath As WChar Ptr, ByVal maxChars As Integer)
  If outPath = NULL OrElse maxChars <= 0 Then Exit Sub
  outPath[0] = 0
  Dim As WChar modPath(519)
  modPath(0) = 0
  Dim As DWORD lenMod = GetModuleFileNameW(hInstanceGlobal, @modPath(0), 520)
  If lenMod > 0 AndAlso lenMod < 520 Then
    Dim As Integer lastSep = -1
    For i As Integer = CInt(lenMod) - 1 To 0 Step -1
      If modPath(i) = Asc("\") OrElse modPath(i) = Asc("/") Then
        lastSep = i
        Exit For
      End If
    Next i
    If lastSep >= 0 Then
      modPath(lastSep + 1) = 0
      lstrcpynW(outPath, @modPath(0), maxChars)
      Dim As Integer curLen = lstrlenW(outPath)
      If curLen < maxChars - 1 Then
        lstrcpynW(@outPath[curLen], WStr("AkelDarkMode.ini"), maxChars - curLen)
      End If
      Exit Sub
    End If
  End If
  lstrcpynW(outPath, WStr("AkelDarkMode.ini"), maxChars)
End Sub

Sub LoadDarkModeSettings()
  Dim As WChar iniPath(519)
  GetDarkModeIniPath(@iniPath(0), 520)
  Dim As UINT themeVal = GetPrivateProfileIntW(WStr("Settings"), WStr("Theme"), 0, @iniPath(0))
  g_bAmoledTheme = IIf(themeVal = 1, TRUE, FALSE)
End Sub

Sub SaveDarkModeSettings()
  Dim As WChar iniPath(519)
  GetDarkModeIniPath(@iniPath(0), 520)
  If g_bAmoledTheme <> FALSE Then
    WritePrivateProfileStringW(WStr("Settings"), WStr("Theme"), WStr("1"), @iniPath(0))
  Else
    WritePrivateProfileStringW(WStr("Settings"), WStr("Theme"), WStr("0"), @iniPath(0))
  End If
End Sub

Sub ApplyDarkPalette()
  If g_bAmoledTheme Then
    g_clrBg = &h000000
    g_clrBgDeep = &h000000
    g_clrBgSurface = &h080808
    g_clrTabInactive = &h000000
    g_clrBtnBg = &h141414
    g_clrBtnHover = &h222222
    g_clrBtnPressed = &h303030
    g_clrMenuHot = &h242424
    g_clrBorder = &h2C2C2C
    g_clrBorderLight = &h3A3A3A
    g_clrDivider = &h1E1E1E
    g_clrDividerSubtle = &h181818
    g_clrGrid = &h1C1C1C
    g_clrActiveLine = &h101010
    g_clrCheckBgGdip = &hFF000000
    g_clrCheckHoverGdip = &hFF141414
    g_clrCheckPressGdip = &hFF222222
    g_clrCheckDisGdip = &hFF0A0A0A
    g_clrCheckBorderGdip = &hFF555555
  Else
    g_clrBg = &h2B2B2B
    g_clrBgDeep = &h202020
    g_clrBgSurface = &h252525
    g_clrTabInactive = &h222222
    g_clrBtnBg = &h333333
    g_clrBtnHover = &h3D3D3D
    g_clrBtnPressed = &h4A4A4A
    g_clrMenuHot = &h454545
    g_clrBorder = &h4A4A4A
    g_clrBorderLight = &h555555
    g_clrDivider = &h3D3D3D
    g_clrDividerSubtle = &h1A1A1A
    g_clrGrid = &h383838
    g_clrActiveLine = &h282828
    g_clrCheckBgGdip = &hFF202020
    g_clrCheckHoverGdip = &hFF262626
    g_clrCheckPressGdip = &hFF1A1A1A
    g_clrCheckDisGdip = &hFF2A2A2A
    g_clrCheckBorderGdip = &hFF6B6B6B
  End If

  If bDarkModeActive Then
    If g_hbrDark <> NULL Then
      DeleteObject(g_hbrDark)
    End If
    g_hbrDark = CreateSolidBrush(g_clrBg)
  End If
End Sub

Sub PaintMenuSeparatorLine(ByVal hWnd As HWND, ByVal isDark As WINBOOL)
  Dim As MENUBARINFO mbi
  mbi.cbSize = SizeOf(MENUBARINFO)
  If GetMenuBarInfo(hWnd, OBJID_MENU, 0, @mbi) Then
    Dim As RECT rcWindow
    GetWindowRect(hWnd, @rcWindow)
    Dim As POINT ptClient = Type(0, 0)
    ClientToScreen(hWnd, @ptClient)

    Dim As HDC hDC = GetWindowDC(hWnd)
    If hDC Then
      Dim As RECT rcLine
      rcLine.left = 0
      rcLine.right = rcWindow.right - rcWindow.left
      rcLine.top = mbi.rcBar.bottom - rcWindow.top - 1
      rcLine.bottom = ptClient.y - rcWindow.top
      If rcLine.bottom <= rcLine.top Then
        rcLine.bottom = rcLine.top + 2
      End If
      Dim As HBRUSH hBrush = IIf(isDark, g_hbrDark, GetSysColorBrush(COLOR_BTNFACE))
      FillRect(hDC, @rcLine, hBrush)
      ReleaseDC(hWnd, hDC)
    End If
  End If
End Sub

Sub InitDarkModeAPIs()
  Static As WINBOOL bInit = FALSE
  If bInit Then
    Exit Sub
  End If
  bInit = TRUE

  Dim hNtdll As HMODULE = GetModuleHandle("ntdll.dll")
  If hNtdll = NULL Then
    Exit Sub
  End If

  Dim RtlGetNtVersionNumbers As fnRtlGetNtVersionNumbers = Cast(fnRtlGetNtVersionNumbers, GetProcAddress(hNtdll, "RtlGetNtVersionNumbers"))
  If RtlGetNtVersionNumbers = NULL Then
    Exit Sub
  End If

  Dim As DWORD major, minor
  RtlGetNtVersionNumbers(@major, @minor, @g_buildNumber)
  g_buildNumber And= &h0FFFFFFF

  If major >= 10 And g_buildNumber >= 17763 Then
    Dim hUxtheme As HMODULE = GetModuleHandle("uxtheme.dll")
    If hUxtheme = NULL Then
      hUxtheme = LoadLibrary("uxtheme.dll")
    End If
    If hUxtheme Then
      _AllowDarkModeForWindow = Cast(fnAllowDarkModeForWindow, GetProcAddress(hUxtheme, Cast(LPCSTR, 133)))
      _SetPreferredAppMode = Cast(fnSetPreferredAppMode, GetProcAddress(hUxtheme, Cast(LPCSTR, 135)))
      _FlushMenuThemes = Cast(fnFlushMenuThemes, GetProcAddress(hUxtheme, Cast(LPCSTR, 136)))
      _SetWindowTheme = Cast(fnSetWindowTheme, GetProcAddress(hUxtheme, "SetWindowTheme"))
      _SetWindowCompositionAttribute = Cast(fnSetWindowCompositionAttribute, GetProcAddress(GetModuleHandle("user32.dll"), "SetWindowCompositionAttribute"))
      If (_AllowDarkModeForWindow <> 0) And (_SetPreferredAppMode <> 0) Then
        g_darkModeSupported = TRUE
      End If
    End If
  End If

  Dim hComctl As HMODULE = GetModuleHandle("comctl32.dll")
  If hComctl = NULL Then
    hComctl = LoadLibrary("comctl32.dll")
  End If
  If hComctl Then
    _ImageList_Draw = Cast(fnImageList_Draw, GetProcAddress(hComctl, "ImageList_Draw"))
  End If

  Dim hDwmapi As HMODULE = GetModuleHandle("dwmapi.dll")
  If hDwmapi = NULL Then
    hDwmapi = LoadLibrary("dwmapi.dll")
  End If
  If hDwmapi Then
    _DwmSetWindowAttribute = Cast(fnDwmSetWindowAttribute, GetProcAddress(hDwmapi, "DwmSetWindowAttribute"))
  End If
End Sub

Sub RefreshTitleBarThemeColor(ByVal hWnd As HWND, ByVal isDark As WINBOOL)
  If g_darkModeSupported = FALSE Then
    Exit Sub
  End If

  If _AllowDarkModeForWindow Then
    _AllowDarkModeForWindow(hWnd, isDark)
  End If

  If _SetPreferredAppMode Then
    If isDark Then
      _SetPreferredAppMode(2)
    Else
      _SetPreferredAppMode(3)
    End If
  End If

  If _FlushMenuThemes Then
    _FlushMenuThemes()
  End If

  Dim dark As BOOL = isDark
  If g_buildNumber < 18362 Then
    SetPropW(hWnd, WStr("UseImmersiveDarkModeColors"), Cast(HANDLE, Cast(INT_PTR, dark)))
  ElseIf _SetWindowCompositionAttribute Then
    Dim wcData As WINDOWCOMPOSITIONATTRIBDATA
    wcData.Attrib = WCA_USEDARKMODECOLORS
    wcData.pvData = @dark
    wcData.cbData = SizeOf(dark)
    _SetWindowCompositionAttribute(hWnd, @wcData)
  End If

  If _DwmSetWindowAttribute <> NULL AndAlso g_buildNumber >= 22000 Then
    Dim As COLORREF capClr = IIf(isDark <> FALSE AndAlso g_bAmoledTheme <> FALSE, &h00000000, &hFFFFFFFF)
    _DwmSetWindowAttribute(hWnd, 35, @capClr, SizeOf(capClr))
  End If

  Dim As RECT rc
  GetWindowRect(hWnd, @rc)
  SetWindowPos(hWnd, NULL, 0, 0, rc.right - rc.left, rc.bottom - rc.top + 1, SWP_NOMOVE Or SWP_NOZORDER Or SWP_NOACTIVATE)
  SetWindowPos(hWnd, NULL, 0, 0, rc.right - rc.left, rc.bottom - rc.top, SWP_NOMOVE Or SWP_NOZORDER Or SWP_NOACTIVATE Or SWP_FRAMECHANGED)

  SendMessageW(hWnd, WM_NCACTIVATE, False, 0)
  SendMessageW(hWnd, WM_NCACTIVATE, True, 0)
  If GetMenu(hWnd) <> NULL Then
    DrawMenuBar(hWnd)
  End If

  PaintMenuSeparatorLine(hWnd, isDark)

  RedrawWindow(hWnd, NULL, NULL, RDW_FRAME Or RDW_INVALIDATE Or RDW_UPDATENOW Or RDW_ALLCHILDREN)
End Sub

Extern "windows"
Function NewEditProc(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM) As LRESULT
  Dim As WNDPROC oldProc = Cast(WNDPROC, GetPropW(hWnd, WStr("OldEditProc")))
  If oldProc = NULL Then Return DefWindowProcW(hWnd, uMsg, wParam, lParam)

  If bDarkModeActive Then
    Select Case uMsg
      Case WM_NCPAINT, WM_NCACTIVATE
        Dim As LRESULT lRes = CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
        Dim As HDC hdc = GetWindowDC(hWnd)
        If hdc Then
          Dim As RECT rc
          GetWindowRect(hWnd, @rc)
          Dim As Integer w = rc.right - rc.left
          Dim As Integer h = rc.bottom - rc.top
          
          Dim As LONG exStyle = GetWindowLongW(hWnd, GWL_EXSTYLE)
          Dim As Integer cx = 0, cy = 0
          If (exStyle And WS_EX_CLIENTEDGE) Then
            cx = GetSystemMetrics(SM_CXEDGE)
            cy = GetSystemMetrics(SM_CYEDGE)
          ElseIf (GetWindowLongW(hWnd, GWL_STYLE) And WS_BORDER) Then
            cx = GetSystemMetrics(SM_CXBORDER)
            cy = GetSystemMetrics(SM_CYBORDER)
          End If

          If cx > 0 AndAlso cy > 0 Then
            Dim As HBRUSH hbrBg = CreateSolidBrush(g_clrBgDeep)
            Dim As RECT rLeft = Type(0, 0, cx, h)
            Dim As RECT rTop = Type(0, 0, w, cy)
            Dim As RECT rRight = Type(w - cx, 0, w, h)
            Dim As RECT rBottom = Type(0, h - cy, w, h)

            FillRect(hdc, @rLeft, hbrBg)
            FillRect(hdc, @rTop, hbrBg)
            FillRect(hdc, @rRight, hbrBg)
            FillRect(hdc, @rBottom, hbrBg)
            DeleteObject(hbrBg)

            Dim As HBRUSH hbrBorder = CreateSolidBrush(g_clrBorder)
            Dim As RECT rBLeft = Type(0, 0, 1, h)
            Dim As RECT rBTop = Type(0, 0, w, 1)
            Dim As RECT rBRight = Type(w - 1, 0, w, h)
            Dim As RECT rBBottom = Type(0, h - 1, w, h)

            FillRect(hdc, @rBLeft, hbrBorder)
            FillRect(hdc, @rBTop, hbrBorder)
            FillRect(hdc, @rBRight, hbrBorder)
            FillRect(hdc, @rBBottom, hbrBorder)
            DeleteObject(hbrBorder)
          End If
          ReleaseDC(hWnd, hdc)
        End If
        Return lRes

      Case WM_DRAWITEM
        Dim As DRAWITEMSTRUCT Ptr pdis = Cast(DRAWITEMSTRUCT Ptr, lParam)
        If pdis <> NULL AndAlso pdis->CtlType = ODT_MENU Then
          Return HandleDarkOwnerDrawMenuItem(hWnd, uMsg, wParam, lParam, oldProc, False)
        End If

      Case WM_ENABLE
        Dim As LRESULT lRes = CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
        If wParam = FALSE Then
          SendMessageW(hWnd, EM_SETBKGNDCOLOR, 0, Cast(LPARAM, g_clrBgDeep))
        End If
        Return lRes
    End Select
  End If

  If uMsg = WM_DESTROY Then
    SetWindowLongPtrW(hWnd, GWLP_WNDPROC, Cast(LONG_PTR, oldProc))
    RemovePropW(hWnd, WStr("OldEditProc"))
  End If

  Return CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
End Function
End Extern

Sub ApplyThemeToEditWindow(ByVal hWnd As HWND, ByVal isDark As WINBOOL)
  If _AllowDarkModeForWindow Then
    _AllowDarkModeForWindow(hWnd, isDark)
  End If
  If _SetWindowTheme Then
    If isDark Then
      _SetWindowTheme(hWnd, WStr("DarkMode_Explorer"), NULL)
    Else
      _SetWindowTheme(hWnd, NULL, NULL)
    End If
  End If

  If isDark Then
    If GetPropW(hWnd, WStr("OldEditProc")) = NULL Then
      Dim As WNDPROC oldProc = Cast(WNDPROC, SetWindowLongPtrW(hWnd, GWLP_WNDPROC, Cast(LONG_PTR, @NewEditProc)))
      If oldProc <> NULL Then
        SetPropW(hWnd, WStr("OldEditProc"), Cast(HANDLE, oldProc))
      End If
    End If
  Else
    Dim As WNDPROC oldProc = Cast(WNDPROC, GetPropW(hWnd, WStr("OldEditProc")))
    If oldProc <> NULL Then
      SetWindowLongPtrW(hWnd, GWLP_WNDPROC, Cast(LONG_PTR, oldProc))
      RemovePropW(hWnd, WStr("OldEditProc"))
    End If
  End If

  Dim As WChar className(63)
  GetClassNameW(hWnd, @className(0), 64)
  If lstrcmpiW(@className(0), WStr("RichEdit20W")) = 0 OrElse lstrcmpiW(@className(0), WStr("RichEdit20A")) = 0 OrElse _
     lstrcmpiW(@className(0), WStr("AkelEditW")) = 0 OrElse lstrcmpiW(@className(0), WStr("AkelEditA")) = 0 Then
    If isDark Then
      Dim As MY_AECOLORS aec
      aec.dwFlags = AECLR_CARET Or AECLR_BASICTEXT Or AECLR_BASICBK Or AECLR_SELTEXT Or AECLR_SELBK Or AECLR_ACTIVELINETEXT Or AECLR_ACTIVELINEBK Or AECLR_ACTIVELINEBORDER
      aec.crCaret = &hE0E0E0
      aec.crBasicText = &hE0E0E0
      aec.crBasicBk = g_clrBgDeep
      aec.crSelText = &hFFFFFF
      aec.crSelBk = g_clrBorder
      aec.crActiveLineText = &hE0E0E0
      aec.crActiveLineBk = g_clrActiveLine
      aec.crActiveLineBorder = g_clrGrid
      SendMessageW(hWnd, AEM_SETCOLORS, 0, Cast(LPARAM, @aec))

      SendMessageW(hWnd, EM_SETBKGNDCOLOR, 0, Cast(LPARAM, g_clrBgDeep))
      Dim As MY_CHARFORMATW cf
      cf.cbSize = SizeOf(MY_CHARFORMATW)
      cf.dwMask = CFM_COLOR
      cf.dwEffects = 0
      cf.crTextColor = &hE0E0E0
      SendMessageW(hWnd, EM_SETCHARFORMAT, SCF_DEFAULT, Cast(LPARAM, @cf))
      SendMessageW(hWnd, EM_SETCHARFORMAT, SCF_ALL, Cast(LPARAM, @cf))
    Else
      Dim As MY_AECOLORS aec
      aec.dwFlags = AECLR_DEFAULT Or AECLR_CARET Or AECLR_BASICTEXT Or AECLR_BASICBK Or AECLR_SELTEXT Or AECLR_SELBK Or AECLR_ACTIVELINETEXT Or AECLR_ACTIVELINEBK Or AECLR_ACTIVELINEBORDER
      SendMessageW(hWnd, AEM_SETCOLORS, 0, Cast(LPARAM, @aec))

      SendMessageW(hWnd, EM_SETBKGNDCOLOR, 1, 0)
      Dim As MY_CHARFORMATW cf
      cf.cbSize = SizeOf(MY_CHARFORMATW)
      cf.dwMask = CFM_COLOR
      cf.dwEffects = CFE_AUTOCOLOR
      SendMessageW(hWnd, EM_SETCHARFORMAT, SCF_DEFAULT, Cast(LPARAM, @cf))
      SendMessageW(hWnd, EM_SETCHARFORMAT, SCF_ALL, Cast(LPARAM, @cf))
    End If
  ElseIf isDark AndAlso IsWindowEnabled(hWnd) = FALSE Then
    SendMessageW(hWnd, EM_SETBKGNDCOLOR, 0, Cast(LPARAM, g_clrBgDeep))
  End If

  SetWindowPos(hWnd, NULL, 0, 0, 0, 0, SWP_NOMOVE Or SWP_NOSIZE Or SWP_NOZORDER Or SWP_FRAMECHANGED)
  RedrawWindow(hWnd, NULL, NULL, RDW_FRAME Or RDW_INVALIDATE Or RDW_UPDATENOW)
End Sub

Function EnumEditWindowsProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  Dim As WChar className(63)
  GetClassNameW(hWndChild, @className(0), 64)
  If lstrcmpiW(@className(0), WStr("AkelEditW")) = 0 OrElse _
     lstrcmpiW(@className(0), WStr("AkelEditA")) = 0 OrElse _
     lstrcmpiW(@className(0), WStr("RichEdit20W")) = 0 OrElse _
     lstrcmpiW(@className(0), WStr("RichEdit20A")) = 0 Then
    ApplyThemeToEditWindow(hWndChild, bDarkModeActive)
  End If
  Return TRUE
End Function

Sub RefreshAllEditWindowsTheme(ByVal hWndMain As HWND)
  EnumChildWindows(hWndMain, Cast(WNDENUMPROC, @EnumEditWindowsProc), 0)
End Sub

Function EnumUnhookEditProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  Dim As WNDPROC oldProc = Cast(WNDPROC, GetPropW(hWndChild, WStr("OldEditProc")))
  If oldProc <> NULL Then
    SetWindowLongPtrW(hWndChild, GWLP_WNDPROC, Cast(LONG_PTR, oldProc))
    RemovePropW(hWndChild, WStr("OldEditProc"))
  End If
  Return TRUE
End Function

Sub UnhookAllEditWindows(ByVal hWndMain As HWND)
  If hWndMain <> NULL Then
    EnumChildWindows(hWndMain, Cast(WNDENUMPROC, @EnumUnhookEditProc), 0)
  End If
End Sub