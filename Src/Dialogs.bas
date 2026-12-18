Extern "windows"
Declare Function DialogProcHook(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM) As LRESULT
End Extern

Function CreateDarkCheckboxes(ByVal bgColor As COLORREF) As HIMAGELIST
  Dim As HIMAGELIST hIL = ImageList_Create(16, 16, ILC_COLOR32 Or ILC_MASK, 2, 0)
  Dim As HDC hDC = GetDC(NULL)
  Dim As HDC hdcMem = CreateCompatibleDC(hDC)

  Dim As BITMAPINFO bmi
  bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
  bmi.bmiHeader.biWidth = 32
  bmi.bmiHeader.biHeight = -16
  bmi.bmiHeader.biPlanes = 1
  bmi.bmiHeader.biBitCount = 32
  bmi.bmiHeader.biCompression = BI_RGB

  Dim As Any Ptr pBits
  Dim As HBITMAP hbm = CreateDIBSection(hDC, @bmi, DIB_RGB_COLORS, @pBits, NULL, 0)
  Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hdcMem, hbm))

  Dim As HBRUSH hBg = CreateSolidBrush(bgColor)
  Dim As RECT rcFull = Type(0, 0, 32, 16)
  FillRect(hdcMem, @rcFull, hBg)
  DeleteObject(hBg)

  Dim As GpGraphics Ptr g
  GdipCreateFromHDC(hdcMem, @g)
  GdipSetSmoothingMode(g, SmoothingModeAntiAlias)

  Dim As DWORD borderColor = g_clrCheckBorderGdip
  Dim As DWORD bgFillColor = g_clrCheckBgGdip
  Dim As DWORD checkColor = &hFFFFFFFF

  Dim As GpPen Ptr borderPen
  Dim As GpSolidFill Ptr bgBrush
  Dim As GpPen Ptr checkPen

  GdipCreatePen1(borderColor, 1.0, UnitPixel, @borderPen)
  GdipCreateSolidFill(bgFillColor, @bgBrush)
  GdipCreatePen1(checkColor, 1.6, UnitPixel, @checkPen)
  GdipSetPenStartCap(checkPen, LineCapRound)
  GdipSetPenEndCap(checkPen, LineCapRound)

  GdipFillRectangle(g, Cast(GpBrush Ptr, bgBrush), 2, 2, 12, 12)
  GdipDrawRectangle(g, borderPen, 2, 2, 12, 12)

  GdipFillRectangle(g, Cast(GpBrush Ptr, bgBrush), 16 + 2, 2, 12, 12)
  GdipDrawRectangle(g, borderPen, 16 + 2, 2, 12, 12)
  GdipDrawLine(g, checkPen, 16 + 4, 8, 16 + 7, 11)
  GdipDrawLine(g, checkPen, 16 + 7, 11, 16 + 12, 5)

  GdipDeletePen(borderPen)
  GdipDeleteBrush(Cast(GpBrush Ptr, bgBrush))
  GdipDeletePen(checkPen)
  GdipDeleteGraphics(g)

  SelectObject(hdcMem, ohbm)
  ImageList_Add(hIL, hbm, NULL)

  DeleteObject(hbm)
  DeleteDC(hdcMem)
  ReleaseDC(NULL, hDC)

  Return hIL
End Function

Function EnumInvalidatePageProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  Dim As WChar className(63)
  GetClassNameW(hWndChild, @className(0), 64)
  If lstrcmpiW(@className(0), WStr("#32770")) = 0 Then
    If IsWindowVisible(hWndChild) Then
      InvalidateRect(hWndChild, NULL, TRUE)
    End If
  End If
  Return TRUE
End Function

Function PlacesBarSubclassProc(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM, ByVal uIdSubclass As UINT_PTR, ByVal dwRefData As DWORD_PTR) As LRESULT
  If uMsg = WM_NCDESTROY Then
    RemovePropW(hWnd, WStr("PlacesHot"))
    RemoveWindowSubclass(hWnd, @PlacesBarSubclassProc, uIdSubclass)
    Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
  End If

  If bDarkModeActive Then
    Select Case uMsg
      Case WM_ERASEBKGND
        Dim As RECT rc
        GetClientRect(hWnd, @rc)
        Dim As HBRUSH hbr = CreateSolidBrush(g_clrBgSurface)
        FillRect(Cast(HDC, wParam), @rc, hbr)
        DeleteObject(hbr)
        Return 1

      Case WM_NCPAINT, WM_NCACTIVATE
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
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
            Dim As HBRUSH hbrBg = CreateSolidBrush(g_clrBgSurface)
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

      Case WM_MOUSEMOVE
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        Dim As Integer hotItem = SendMessageW(hWnd, TB_GETHOTITEM, 0, 0)
        Dim As Integer oldHot = Cast(Integer, GetPropW(hWnd, WStr("PlacesHot"))) - 1
        If hotItem <> oldHot Then
          SetPropW(hWnd, WStr("PlacesHot"), Cast(HANDLE, hotItem + 1))
          InvalidateRect(hWnd, NULL, FALSE)
          Dim As TRACKMOUSEEVENT tme
          tme.cbSize = SizeOf(TRACKMOUSEEVENT)
          tme.dwFlags = TME_LEAVE
          tme.hwndTrack = hWnd
          TrackMouseEvent(@tme)
        End If
        Return lRes

      Case WM_MOUSELEAVE
        RemovePropW(hWnd, WStr("PlacesHot"))
        InvalidateRect(hWnd, NULL, FALSE)

      Case WM_PAINT
        Dim As PAINTSTRUCT ps
        Dim As HDC hDC = BeginPaint(hWnd, @ps)
        Dim As RECT rcClient
        GetClientRect(hWnd, @rcClient)

        Dim As HDC hdcMem = CreateCompatibleDC(hDC)
        Dim As HBITMAP hbm = CreateCompatibleBitmap(hDC, rcClient.right - rcClient.left, rcClient.bottom - rcClient.top)
        Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hdcMem, hbm))

        Dim As HBRUSH hbrBg = CreateSolidBrush(g_clrBgSurface)
        FillRect(hdcMem, @rcClient, hbrBg)
        DeleteObject(hbrBg)

        Dim As Integer btnCount = SendMessageW(hWnd, TB_BUTTONCOUNT, 0, 0)
        Dim As Integer hotItem = SendMessageW(hWnd, TB_GETHOTITEM, 0, 0)
        Dim As Any Ptr hIL = Cast(Any Ptr, SendMessageW(hWnd, TB_GETIMAGELIST, 0, 0))

        Dim As HFONT hFont = Cast(HFONT, SendMessageW(hWnd, WM_GETFONT, 0, 0))
        Dim As HFONT oldFont = NULL
        If hFont Then oldFont = Cast(HFONT, SelectObject(hdcMem, hFont))
        SetBkMode(hdcMem, TRANSPARENT)

        Dim As Integer iconW = GetSystemMetrics(SM_CXICON)
        Dim As Integer iconH = GetSystemMetrics(SM_CYICON)

        For i As Integer = 0 To btnCount - 1
          Dim As TBBUTTON tbb
          If SendMessageW(hWnd, TB_GETBUTTON, i, Cast(LPARAM, @tbb)) Then
            If (tbb.fsState And TBSTATE_HIDDEN) = 0 Then
              Dim As RECT rcBtn
              If SendMessageW(hWnd, TB_GETITEMRECT, i, Cast(LPARAM, @rcBtn)) Then
                Dim As Boolean isChecked = ((tbb.fsState And TBSTATE_CHECKED) <> 0)
                Dim As Boolean isPressed = ((tbb.fsState And TBSTATE_PRESSED) <> 0)
                Dim As Boolean isHot = (i = hotItem)

                If isPressed OrElse isChecked OrElse isHot Then
                  Dim As COLORREF btnBg = g_clrBtnHover
                  If isPressed Then
                    btnBg = g_clrBtnPressed
                  ElseIf isChecked Then
                    btnBg = g_clrBtnBg
                  End If
                  Dim As RECT rcFill = rcBtn
                  InflateRect(@rcFill, -2, -2)
                  Dim As HBRUSH hbrItem = CreateSolidBrush(btnBg)
                  FillRect(hdcMem, @rcFill, hbrItem)
                  DeleteObject(hbrItem)

                  Dim As HPEN hPen = CreatePen(PS_SOLID, 1, g_clrBorderLight)
                  Dim As HPEN oldPen = Cast(HPEN, SelectObject(hdcMem, hPen))
                  Dim As HBRUSH oldBrush = Cast(HBRUSH, SelectObject(hdcMem, GetStockObject(NULL_BRUSH)))
                  Rectangle(hdcMem, rcFill.left, rcFill.top, rcFill.right, rcFill.bottom)
                  SelectObject(hdcMem, oldPen)
                  SelectObject(hdcMem, oldBrush)
                  DeleteObject(hPen)
                End If

                Dim As Integer btnH = rcBtn.bottom - rcBtn.top
                Dim As Integer useW = IIf(btnH < 40, GetSystemMetrics(SM_CXSMICON), iconW)
                Dim As Integer useH = IIf(btnH < 40, GetSystemMetrics(SM_CYSMICON), iconH)
                Dim As Integer iconX = rcBtn.left + (rcBtn.right - rcBtn.left - useW) \ 2
                Dim As Integer iconY = rcBtn.top + 6

                If hIL <> NULL AndAlso _ImageList_Draw <> NULL Then
                  _ImageList_Draw(hIL, tbb.iBitmap, hdcMem, iconX, iconY, ILD_TRANSPARENT)
                End If

                Dim As WChar textBuf(255)
                textBuf(0) = 0
                Dim As Integer textLen = SendMessageW(hWnd, TB_GETBUTTONTEXTW, tbb.idCommand, Cast(LPARAM, @textBuf(0)))
                If textLen > 0 Then
                  Dim As RECT rcText = rcBtn
                  rcText.top = iconY + useH + 3
                  rcText.left += 2
                  rcText.right -= 2
                  SetTextColor(hdcMem, IIf(isChecked OrElse isHot, &hFFFFFF, &hE0E0E0))
                  DrawTextW(hdcMem, @textBuf(0), -1, @rcText, DT_CENTER Or DT_WORDBREAK Or DT_NOPREFIX)
                End If
              End If
            End If
          End If
        Next

        If oldFont Then SelectObject(hdcMem, oldFont)
        BitBlt(hDC, rcClient.left, rcClient.top, rcClient.right - rcClient.left, rcClient.bottom - rcClient.top, hdcMem, 0, 0, SRCCOPY)
        SelectObject(hdcMem, ohbm)
        DeleteObject(hbm)
        DeleteDC(hdcMem)
        EndPaint(hWnd, @ps)
        Return 0
    End Select
  End If
  Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
End Function

Function IsMessageBoxDialog(ByVal hWnd As HWND) As WINBOOL
  If (GetWindowLongW(hWnd, GWL_STYLE) And WS_CHILD) <> 0 Then Return FALSE
  If GetDlgItem(hWnd, 720) <> NULL OrElse GetDlgItem(hWnd, 1073) <> NULL Then Return FALSE
  If GetDlgItem(hWnd, 1120) <> NULL Then Return FALSE
  If GetDlgItem(hWnd, &hFFFF) = NULL AndAlso GetDlgItem(hWnd, &h0014) = NULL Then Return FALSE

  Dim As HWND hChild = GetWindow(hWnd, GW_CHILD)
  If hChild = NULL Then Return FALSE
  Dim As WChar szClass(63)
  While hChild <> NULL
    GetClassNameW(hChild, @szClass(0), 64)
    If lstrcmpiW(@szClass(0), WStr("Button")) <> 0 AndAlso lstrcmpiW(@szClass(0), WStr("Static")) <> 0 Then
      Return FALSE
    End If
    hChild = GetWindow(hChild, GW_HWNDNEXT)
  Wend
  Return TRUE
End Function

Sub DarkenComboBoxTheme(ByVal hWndChild As HWND)
  If _SetWindowTheme Then
    If (GetWindowLongW(hWndChild, GWL_STYLE) And &h03) = CBS_DROPDOWNLIST Then
      _SetWindowTheme(hWndChild, WStr("DarkMode_CFD"), NULL)
      SetPropW(hWndChild, WStr("DarkComboCfd"), Cast(HANDLE, 1))
    Else
      _SetWindowTheme(hWndChild, WStr("DarkMode_Explorer"), NULL)
    End If
  End If
  If _AllowDarkModeForWindow Then
    _AllowDarkModeForWindow(hWndChild, TRUE)
  End If
End Sub

Sub DarkenTrackBar(ByVal hWndChild As HWND)
  If _SetWindowTheme Then
    _SetWindowTheme(hWndChild, WStr("DarkMode_Explorer"), NULL)
  End If
  If _AllowDarkModeForWindow Then
    _AllowDarkModeForWindow(hWndChild, TRUE)
  End If
  SetPropW(hWndChild, WStr("DarkTrackBar"), Cast(HANDLE, 1))
  InvalidateRect(hWndChild, NULL, TRUE)
End Sub

Sub DarkenTreeView(ByVal hWndChild As HWND)
  If GetPropW(hWndChild, WStr("DarkTvSaved")) = NULL Then
    SetPropW(hWndChild, WStr("DarkTvBk"), Cast(HANDLE, SendMessageW(hWndChild, TVM_GETBKCOLOR, 0, 0)))
    SetPropW(hWndChild, WStr("DarkTvText"), Cast(HANDLE, SendMessageW(hWndChild, TVM_GETTEXTCOLOR, 0, 0)))
    SetPropW(hWndChild, WStr("DarkTvLine"), Cast(HANDLE, SendMessageW(hWndChild, TVM_GETLINECOLOR, 0, 0)))
    SetPropW(hWndChild, WStr("DarkTvSaved"), Cast(HANDLE, 1))
  End If
  If _SetWindowTheme Then
    _SetWindowTheme(hWndChild, WStr("DarkMode_Explorer"), NULL)
  End If
  If _AllowDarkModeForWindow Then
    _AllowDarkModeForWindow(hWndChild, TRUE)
  End If
  SendMessageW(hWndChild, TVM_SETBKCOLOR, 0, Cast(LPARAM, g_clrBgDeep))
  SendMessageW(hWndChild, TVM_SETTEXTCOLOR, 0, Cast(LPARAM, &hE0E0E0))
  SendMessageW(hWndChild, TVM_SETLINECOLOR, 0, Cast(LPARAM, g_clrBorder))
  SetWindowSubclass(hWndChild, @ListBoxSubclassProc, 112, 0)
End Sub

Function EnumDlgChildProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  Dim As WChar className(63)
  GetClassNameW(hWndChild, @className(0), 64)

  If lstrcmpiW(@className(0), WStr("#32770")) = 0 Then
    If GetPropW(hWndChild, WStr("OldDlgProc")) = NULL Then
      Dim As WNDPROC oldProc = Cast(WNDPROC, SetWindowLongPtrW(hWndChild, GWLP_WNDPROC, Cast(LONG_PTR, @DialogProcHook)))
      If oldProc <> NULL Then
        SetPropW(hWndChild, WStr("OldDlgProc"), Cast(HANDLE, oldProc))
        InvalidateRect(hWndChild, NULL, TRUE)
      End If
    End If
  End If

  Dim As Integer ctrlId = GetDlgCtrlID(hWndChild)

  If lstrcmpiW(@className(0), WStr("Static")) = 0 Then
    Dim As LONG style = GetWindowLongW(hWndChild, GWL_STYLE)
    Dim As LONG typeMask = style And SS_TYPEMASK
    If typeMask = SS_ETCHEDHORZ Then
      SetWindowSubclass(hWndChild, @StaticSubclassProc, 106, 0)
    ElseIf ctrlId = 1092 OrElse ctrlId = 1093 Then
      SetWindowSubclass(hWndChild, @SampleBoxSubclassProc, 111, 0)
    ElseIf ctrlId = 720 OrElse ctrlId = 721 Then
      SetWindowSubclass(hWndChild, @ColorSwatchSubclassProc, 113, 0)
    ElseIf (GetWindowLongW(hWndChild, GWL_EXSTYLE) And WS_EX_STATICEDGE) Then
      SetWindowSubclass(hWndChild, @EditSubclassProc, 107, 0)
    End If
  End If

  If lstrcmpiW(@className(0), WStr("Button")) = 0 Then
    Dim As LONG btnStyle = GetWindowLongW(hWndChild, GWL_STYLE) And &h0F
    If btnStyle <> BS_OWNERDRAW Then
      If _SetWindowTheme Then
        _SetWindowTheme(hWndChild, WStr(""), WStr(""))
      End If
      SetWindowSubclass(hWndChild, @ButtonSubclassProc, 105, 0)
    Else
      HookAkelDrawnButton(hWndChild)
      SetWindowSubclass(hWndChild, @OwnerButtonSubclassProc, 121, 0)
    End If
  End If

  If lstrcmpiW(@className(0), WStr("Edit")) = 0 Then
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, WStr("DarkMode_Explorer"), NULL)
    End If
    If _AllowDarkModeForWindow Then
      _AllowDarkModeForWindow(hWndChild, TRUE)
    End If
    SetWindowSubclass(hWndChild, @EditSubclassProc, 107, 0)
  End If

  If lstrcmpiW(@className(0), WStr("msctls_hotkey32")) = 0 Then
    SetWindowSubclass(hWndChild, @EditSubclassProc, 107, 0)
    SetWindowSubclass(hWndChild, @HotKeySubclassProc, 120, 0)
  End If

  If lstrcmpiW(@className(0), WStr("AkelEditW")) = 0 OrElse _
     lstrcmpiW(@className(0), WStr("AkelEditA")) = 0 OrElse _
     lstrcmpiW(@className(0), WStr("RichEdit20W")) = 0 OrElse _
     lstrcmpiW(@className(0), WStr("RichEdit20A")) = 0 Then
    ApplyThemeToEditWindow(hWndChild, TRUE)
  End If

  If lstrcmpiW(@className(0), WStr("ComboBoxEx32")) = 0 Then
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, WStr("DarkMode_Explorer"), NULL)
    End If
    If _AllowDarkModeForWindow Then
      _AllowDarkModeForWindow(hWndChild, TRUE)
    End If
    SetWindowSubclass(hWndChild, @ComboBoxExSubclassProc, 115, 0)
  End If

  If lstrcmpiW(@className(0), WStr("ToolbarWindow32")) = 0 AndAlso ctrlId = 1184 Then
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, WStr("DarkMode_Explorer"), NULL)
    End If
    If _AllowDarkModeForWindow Then
      _AllowDarkModeForWindow(hWndChild, TRUE)
    End If
    SetWindowSubclass(hWndChild, @PlacesBarSubclassProc, 114, 0)
    InvalidateRect(hWndChild, NULL, TRUE)
  End If

  If lstrcmpiW(@className(0), WStr("ComboBox")) = 0 Then
    DarkenComboBoxTheme(hWndChild)
    SetWindowSubclass(hWndChild, @ComboBoxSubclassProc, 108, 0)
  End If

  If lstrcmpiW(@className(0), WStr("ListBox")) = 0 OrElse lstrcmpiW(@className(0), WStr("ComboLBox")) = 0 Then
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, WStr("DarkMode_Explorer"), NULL)
    End If
    If _AllowDarkModeForWindow Then
      _AllowDarkModeForWindow(hWndChild, TRUE)
    End If
    SetWindowSubclass(hWndChild, @ListBoxSubclassProc, 112, 0)
  End If

  If lstrcmpiW(@className(0), WStr("msctls_updown32")) = 0 Then
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, WStr(""), WStr(""))
    End If
    SetWindowSubclass(hWndChild, @UpDownSubclassProc, 110, 0)
  End If

  If lstrcmpiW(@className(0), WStr("SysTabControl32")) = 0 Then
    SetWindowSubclass(hWndChild, @DialogTabSubclassProc, 109, 0)
  End If

  If lstrcmpiW(@className(0), WStr("msctls_trackbar32")) = 0 Then
    DarkenTrackBar(hWndChild)
  End If

  If lstrcmpiW(@className(0), WStr("SysTreeView32")) = 0 Then
    DarkenTreeView(hWndChild)
  End If

  If lstrcmpiW(@className(0), WStr("SysListView32")) = 0 Then
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, WStr("DarkMode_Explorer"), NULL)
    End If
    If _AllowDarkModeForWindow Then
      _AllowDarkModeForWindow(hWndChild, TRUE)
    End If

    Dim As DWORD exStyle = SendMessageW(hWndChild, LVM_GETEXTENDEDLISTVIEWSTYLE, 0, 0)
    exStyle Or= LVS_EX_DOUBLEBUFFER
    exStyle And= Not LVS_EX_GRIDLINES
    SendMessageW(hWndChild, LVM_SETEXTENDEDLISTVIEWSTYLE, 0, exStyle)

    SetWindowSubclass(hWndChild, @ListViewSubclassProc, 103, 0)

    SendMessageW(hWndChild, LVM_SETBKCOLOR, 0, Cast(LPARAM, g_clrBgDeep))
    SendMessageW(hWndChild, LVM_SETTEXTCOLOR, 0, Cast(LPARAM, &hFFFFFF))
    SendMessageW(hWndChild, LVM_SETTEXTBKCOLOR, 0, Cast(LPARAM, g_clrBgDeep))

    Dim As HWND hHeader = Cast(HWND, SendMessageW(hWndChild, LVM_GETHEADER, 0, 0))
    If hHeader <> NULL Then
      SetWindowSubclass(hHeader, @HeaderSubclassProc, 102, 0)
    End If

    Dim As HIMAGELIST hOldIL = Cast(HIMAGELIST, SendMessageW(hWndChild, LVM_GETIMAGELIST, LVSIL_STATE, 0))
    If (exStyle And LVS_EX_CHECKBOXES) <> 0 OrElse hOldIL <> NULL Then
      Dim As HIMAGELIST hNewIL = CreateDarkCheckboxes(g_clrBgDeep)
      SendMessageW(hWndChild, LVM_SETIMAGELIST, LVSIL_STATE, Cast(LPARAM, hNewIL))
      If hOldIL <> NULL AndAlso hOldIL <> hNewIL Then ImageList_Destroy(hOldIL)
    End If
  End If

  Return TRUE
End Function

Function GetFontSampleRect(ByVal hWnd As HWND, ByVal pRc As RECT Ptr) As WINBOOL
  Dim As HWND hGroup = GetDlgItem(hWnd, 1073)
  Dim As HWND hFontBox = GetDlgItem(hWnd, 1136)
  If hGroup = NULL OrElse hFontBox = NULL Then Return FALSE

  Dim As HWND hRct = GetDlgItem(hWnd, 1092)
  If hRct <> NULL Then
    GetWindowRect(hRct, pRc)
    MapWindowPoints(NULL, hWnd, Cast(POINT Ptr, pRc), 2)
  Else
    GetWindowRect(hGroup, pRc)
    MapWindowPoints(NULL, hWnd, Cast(POINT Ptr, pRc), 2)
    pRc->left += 8
    pRc->top += 18
    pRc->right -= 8
    pRc->bottom -= 8
  End If
  Return TRUE
End Function

Extern "windows"
Function DialogProcHook(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM) As LRESULT
  Dim As WNDPROC oldProc = Cast(WNDPROC, GetPropW(hWnd, WStr("OldDlgProc")))
  If oldProc = NULL Then Return DefWindowProcW(hWnd, uMsg, wParam, lParam)

  If bDarkModeActive Then
    Select Case uMsg
      Case WM_TIMER
        If wParam = 1001 Then
          KillTimer(hWnd, 1001)
          EnumChildWindows(hWnd, Cast(WNDENUMPROC, @EnumDlgChildProc), 0)
          RedrawWindow(hWnd, NULL, NULL, RDW_ERASE Or RDW_INVALIDATE Or RDW_ALLCHILDREN)
          Return 0
        End If

      Case WM_ERASEBKGND
        Dim As RECT rc
        GetClientRect(hWnd, @rc)
        Dim As HDC hEraseDC = Cast(HDC, wParam)
        Dim As RECT rcSample
        If GetFontSampleRect(hWnd, @rcSample) Then
          ExcludeClipRect(hEraseDC, rcSample.left, rcSample.top, rcSample.right, rcSample.bottom)
        End If
        FillRect(hEraseDC, @rc, g_hbrDark)
        Return 1

      Case WM_PAINT
        Dim As RECT rcSample
        Dim As WINBOOL sampleDirty = FALSE
        If GetFontSampleRect(hWnd, @rcSample) Then
          Dim As RECT rcUpdate, rcHit
          If GetUpdateRect(hWnd, @rcUpdate, FALSE) <> 0 Then
            If IntersectRect(@rcHit, @rcUpdate, @rcSample) <> 0 Then
              sampleDirty = TRUE
              Dim As HDC hPreDC = GetDC(hWnd)
              If hPreDC <> NULL Then
                FillRect(hPreDC, @rcSample, Cast(HBRUSH, GetStockObject(WHITE_BRUSH)))
                ReleaseDC(hWnd, hPreDC)
              End If
            End If
          End If
        End If

        Dim As LRESULT lRes = CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)

        Dim As WINBOOL isFileDlg = (GetDlgItem(hWnd, 1120) <> NULL AndAlso (GetDlgItem(hWnd, 1148) <> NULL OrElse GetDlgItem(hWnd, 1152) <> NULL))
        If isFileDlg OrElse IsMessageBoxDialog(hWnd) Then
          Dim As HDC hDC = GetDC(hWnd)
          If hDC <> NULL Then
            Dim As RECT rcClient
            GetClientRect(hWnd, @rcClient)
            Dim As HRGN hRgn = CreateRectRgnIndirect(@rcClient)
            Dim As HWND hChild = GetWindow(hWnd, GW_CHILD)
            While hChild <> NULL
              If IsWindowVisible(hChild) Then
                Dim As RECT rcChild
                GetWindowRect(hChild, @rcChild)
                MapWindowPoints(NULL, hWnd, Cast(POINT Ptr, @rcChild), 2)
                Dim As HRGN hChildRgn = CreateRectRgnIndirect(@rcChild)
                CombineRgn(hRgn, hRgn, hChildRgn, RGN_DIFF)
                DeleteObject(hChildRgn)
              End If
              hChild = GetWindow(hChild, GW_HWNDNEXT)
            Wend
            FillRgn(hDC, hRgn, g_hbrDark)
            DeleteObject(hRgn)
            ReleaseDC(hWnd, hDC)
          End If
        End If

        Dim As HWND hBox1 = GetDlgItem(hWnd, 720)
        Dim As HWND hBox2 = GetDlgItem(hWnd, 721)
        If hBox1 <> NULL Then
          InvalidateRect(hBox1, NULL, FALSE)
          UpdateWindow(hBox1)
        End If
        If hBox2 <> NULL Then
          InvalidateRect(hBox2, NULL, FALSE)
          UpdateWindow(hBox2)
        End If

        If sampleDirty Then
          Dim As Integer sw = rcSample.right - rcSample.left
          Dim As Integer sh = rcSample.bottom - rcSample.top
          If sw > 0 AndAlso sh > 0 Then
            Dim As HDC hDC = GetDC(hWnd)
            If hDC <> NULL Then
              Dim As HDC hdcMem = CreateCompatibleDC(hDC)
              Dim As BITMAPINFO bmi
              bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
              bmi.bmiHeader.biWidth = sw
              bmi.bmiHeader.biHeight = -sh
              bmi.bmiHeader.biPlanes = 1
              bmi.bmiHeader.biBitCount = 32
              bmi.bmiHeader.biCompression = BI_RGB

              Dim As Any Ptr pBits = NULL
              Dim As HBITMAP hbm = CreateDIBSection(hDC, @bmi, DIB_RGB_COLORS, @pBits, NULL, 0)
              If hbm <> NULL AndAlso pBits <> NULL Then
                Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hdcMem, hbm))
                BitBlt(hdcMem, 0, 0, sw, sh, hDC, rcSample.left, rcSample.top, SRCCOPY)
                GdiFlush()

                Dim As DWORD Ptr pxPtr = Cast(DWORD Ptr, pBits)
                Dim As DWORD bgPx = pxPtr[0] And &h00FFFFFF
                Dim As Integer nBgR = (bgPx Shr 16) And 255
                Dim As Integer nBgG = (bgPx Shr 8) And 255
                Dim As Integer nBgB = bgPx And 255
                If nBgR < 16 Then nBgR = 255
                If nBgG < 16 Then nBgG = 255
                If nBgB < 16 Then nBgB = 255

                Dim As Integer tBgR = g_clrBg And 255
                Dim As Integer fgSpan = 224 - tBgR
                Dim As Integer totalPx = sw * sh
                For i As Integer = 0 To totalPx - 1
                  Dim As DWORD c = pxPtr[i] And &h00FFFFFF
                  If c = bgPx Then
                    pxPtr[i] = g_clrBg
                  Else
                    Dim As Integer r = (c Shr 16) And 255
                    Dim As Integer g = (c Shr 8) And 255
                    Dim As Integer b = c And 255
                    Dim As Integer nr = tBgR + ((nBgR - r) * fgSpan) \ nBgR
                    Dim As Integer ng = tBgR + ((nBgG - g) * fgSpan) \ nBgG
                    Dim As Integer nb = tBgR + ((nBgB - b) * fgSpan) \ nBgB
                    If nr < 0 Then
                      nr = 0
                    ElseIf nr > 255 Then
                      nr = 255
                    End If
                    If ng < 0 Then
                      ng = 0
                    ElseIf ng > 255 Then
                      ng = 255
                    End If
                    If nb < 0 Then
                      nb = 0
                    ElseIf nb > 255 Then
                      nb = 255
                    End If
                    pxPtr[i] = (Cast(DWORD, nr) Shl 16) Or (Cast(DWORD, ng) Shl 8) Or Cast(DWORD, nb)
                  End If
                Next

                BitBlt(hDC, rcSample.left, rcSample.top, sw, sh, hdcMem, 0, 0, SRCCOPY)
                SelectObject(hdcMem, ohbm)
                DeleteObject(hbm)
              End If
              DeleteDC(hdcMem)
              ReleaseDC(hWnd, hDC)
            End If
          End If
        End If

        Dim As HWND hLum = GetDlgItem(hWnd, 702)
        If hLum <> NULL Then
          Dim As HDC hDC = GetDC(hWnd)
          If hDC <> NULL Then
            Dim As HPEN hBorderPen = CreatePen(PS_SOLID, 1, g_clrBorder)
            Dim As HPEN oldPen = Cast(HPEN, SelectObject(hDC, hBorderPen))
            Dim As HBRUSH oldBrush = Cast(HBRUSH, SelectObject(hDC, GetStockObject(NULL_BRUSH)))

            Dim As Integer boxIds(0 To 3) = {702, 709, 713, 714}
            For i As Integer = 0 To 3
              Dim As HWND hBox = GetDlgItem(hWnd, boxIds(i))
              If hBox <> NULL Then
                Dim As RECT rcBox
                GetWindowRect(hBox, @rcBox)
                Dim As POINT p1 = Type(rcBox.left, rcBox.top)
                ScreenToClient(hWnd, @p1)
                Dim As POINT p2 = Type(rcBox.right, rcBox.bottom)
                ScreenToClient(hWnd, @p2)
                Rectangle(hDC, p1.x - 1, p1.y - 1, p2.x + 1, p2.y + 1)
              End If
            Next i

            SelectObject(hDC, oldPen)
            SelectObject(hDC, oldBrush)
            DeleteObject(hBorderPen)
            ReleaseDC(hWnd, hDC)
          End If
        End If

        Dim As LONG style = GetWindowLongW(hWnd, GWL_STYLE)
        If (style And WS_THICKFRAME) <> 0 Then
          Dim As HDC hDC = GetDC(hWnd)
          If hDC <> NULL Then
            Dim As RECT rcGrip
            GetClientRect(hWnd, @rcGrip)
            rcGrip.left = rcGrip.right - GetSystemMetrics(SM_CXVSCROLL)
            rcGrip.top = rcGrip.bottom - GetSystemMetrics(SM_CYVSCROLL)

            FillRect(hDC, @rcGrip, g_hbrDark)

            Dim As Integer gx = rcGrip.right - 4
            Dim As Integer gy = rcGrip.bottom - 4
            For row As Integer = 0 To 2
              For col As Integer = 0 To row
                Dim As Integer px = gx - (row * 3) + (col * 3)
                Dim As Integer py = gy - (col * 3)
                SetPixel(hDC, px, py, &h555555)
                SetPixel(hDC, px + 1, py, &h555555)
                SetPixel(hDC, px, py + 1, &h555555)
                SetPixel(hDC, px + 1, py + 1, &h555555)
              Next col
            Next row

            ReleaseDC(hWnd, hDC)
          End If
        End If
        Return lRes

      Case WM_LBUTTONDOWN, WM_LBUTTONUP
        If uMsg = WM_LBUTTONDOWN Then
          Dim As POINT pt = Type(Cast(SHORT, LOWORD(lParam)), Cast(SHORT, HIWORD(lParam)))

          Dim As HWND hBox1 = GetDlgItem(hWnd, 720)
          If hBox1 <> NULL Then
            Dim As RECT rc1
            GetWindowRect(hBox1, @rc1)
            MapWindowPoints(NULL, hWnd, Cast(POINT Ptr, @rc1), 2)
            If PtInRect(@rc1, pt) Then
              Dim As Integer w = rc1.right - rc1.left
              Dim As Integer h = rc1.bottom - rc1.top
              Dim As Integer pitch_x = w \ 8
              Dim As Integer pitch_y = h \ 6
              If pitch_x > 0 AndAlso pitch_y > 0 Then
                Dim As Integer col = (pt.x - rc1.left) \ pitch_x
                Dim As Integer row = (pt.y - rc1.top) \ pitch_y
                If col >= 0 AndAlso col < 8 AndAlso row >= 0 AndAlso row < 6 Then
                  g_selBasic = row * 8 + col
                End If
              End If
            End If
          End If

          Dim As HWND hBox2 = GetDlgItem(hWnd, 721)
          If hBox2 <> NULL Then
            Dim As RECT rc2
            GetWindowRect(hBox2, @rc2)
            MapWindowPoints(NULL, hWnd, Cast(POINT Ptr, @rc2), 2)
            If PtInRect(@rc2, pt) Then
              Dim As Integer w = rc2.right - rc2.left
              Dim As Integer h = rc2.bottom - rc2.top
              Dim As Integer pitch_x = w \ 8
              Dim As Integer pitch_y = h \ 2
              If pitch_x > 0 AndAlso pitch_y > 0 Then
                Dim As Integer col = (pt.x - rc2.left) \ pitch_x
                Dim As Integer row = (pt.y - rc2.top) \ pitch_y
                If col >= 0 AndAlso col < 8 AndAlso row >= 0 AndAlso row < 2 Then
                  g_selCustom = row * 8 + col
                End If
              End If
            End If
          End If
        End If

        Dim As LRESULT lRes = CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
        Dim As HWND hB1 = GetDlgItem(hWnd, 720)
        Dim As HWND hB2 = GetDlgItem(hWnd, 721)
        If hB1 <> NULL Then
          InvalidateRect(hB1, NULL, FALSE)
          UpdateWindow(hB1)
        End If
        If hB2 <> NULL Then
          InvalidateRect(hB2, NULL, FALSE)
          UpdateWindow(hB2)
        End If
        Return lRes

      Case WM_COMMAND
        Dim As LRESULT lRes = CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
        Dim As WORD notifyCode = HIWORD(wParam)
        Dim As WORD ctrlId = LOWORD(wParam)
        If notifyCode = CBN_SELCHANGE OrElse notifyCode = LBN_SELCHANGE OrElse notifyCode = EN_CHANGE Then
          Dim As RECT rcSample
          If GetFontSampleRect(hWnd, @rcSample) Then
            InvalidateRect(hWnd, @rcSample, FALSE)
          End If
        End If
        If ctrlId = 712 Then
          Dim As Integer r = GetDlgItemInt(hWnd, 706, NULL, FALSE)
          Dim As Integer g = GetDlgItemInt(hWnd, 707, NULL, FALSE)
          Dim As Integer b = GetDlgItemInt(hWnd, 708, NULL, FALSE)
          If g_selCustom >= 0 AndAlso g_selCustom < 16 Then
            g_crCustom(g_selCustom) = MKRGB(r, g, b)
          End If
          Dim As HWND hCust = GetDlgItem(hWnd, 721)
          If hCust <> NULL Then
            InvalidateRect(hCust, NULL, FALSE)
            UpdateWindow(hCust)
          End If
        End If
        If ctrlId = 720 OrElse ctrlId = 721 Then
          Dim As HWND hTarget = GetDlgItem(hWnd, ctrlId)
          If hTarget <> NULL Then
            InvalidateRect(hTarget, NULL, FALSE)
            UpdateWindow(hTarget)
          End If
        End If
        Return lRes

      Case WM_CTLCOLORDLG, WM_CTLCOLORSTATIC, WM_CTLCOLORBTN, WM_CTLCOLORLISTBOX, WM_CTLCOLOREDIT
        If uMsg = WM_CTLCOLORLISTBOX OrElse uMsg = WM_CTLCOLOREDIT Then
          Dim As HWND hCtrl = Cast(HWND, lParam)
          If hCtrl <> NULL AndAlso GetPropW(hCtrl, WStr("DarkThemeApplied")) = NULL Then
            If _AllowDarkModeForWindow Then _AllowDarkModeForWindow(hCtrl, TRUE)
            If _SetWindowTheme Then _SetWindowTheme(hCtrl, WStr("DarkMode_Explorer"), NULL)
            SetPropW(hCtrl, WStr("DarkThemeApplied"), Cast(HANDLE, 1))
          End If
        End If
        SetTextColor(Cast(HDC, wParam), &hE0E0E0)
        SetBkColor(Cast(HDC, wParam), g_clrBg)
        Return Cast(LRESULT, g_hbrDark)

      Case WM_DRAWITEM
        Dim As DRAWITEMSTRUCT Ptr pdis = Cast(DRAWITEMSTRUCT Ptr, lParam)
        If pdis->CtlType = ODT_MENU Then
          Return HandleDarkOwnerDrawMenuItem(hWnd, uMsg, wParam, lParam, oldProc, False)
        End If
        If pdis->CtlType = ODT_BUTTON Then
          SetPropW(pdis->hwndItem, WStr("DarkDrawItemSeen"), Cast(HANDLE, 1))
          Dim As LRESULT lRes = CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)

          Dim As RECT rc = pdis->rcItem
          Dim As Integer w = rc.right - rc.left
          Dim As Integer h = rc.bottom - rc.top
          Dim As Integer cx = (rc.left + rc.right) \ 2
          Dim As Integer cy = (rc.top + rc.bottom) \ 2
          Dim As COLORREF boxColor = GetPixel(pdis->hDC, cx, cy)

          Dim As Boolean isArrowBtn = (pdis->CtlID = 2505)
          If Not isArrowBtn AndAlso w > 4 AndAlso h > 4 AndAlso w <= 36 AndAlso h <= 36 Then
            For yy As Integer = rc.top + 2 To rc.bottom - 3
              For xx As Integer = rc.left + 2 To rc.right - 3
                If GetPixel(pdis->hDC, xx, yy) <> boxColor Then
                  isArrowBtn = True
                  Exit For
                End If
              Next xx
              If isArrowBtn Then Exit For
            Next yy
          End If

          If isArrowBtn Then
            Dim As Boolean isSelected = ((pdis->itemState And ODS_SELECTED) <> 0)
            Dim As Boolean isDisabled = ((pdis->itemState And ODS_DISABLED) <> 0)
            Dim As COLORREF bgClr = IIf(isSelected, g_clrBtnPressed, g_clrBtnBg)
            Dim As COLORREF fgClr = IIf(isDisabled, &h777777, &hE0E0E0)

            For yy As Integer = rc.top + 2 To rc.bottom - 3
              For xx As Integer = rc.left + 2 To rc.right - 3
                Dim As COLORREF px = GetPixel(pdis->hDC, xx, yy)
                Dim As Integer r = px And 255
                Dim As Integer g = (px Shr 8) And 255
                Dim As Integer b = (px Shr 16) And 255
                If r < 96 AndAlso g < 96 AndAlso b < 96 Then
                  SetPixel(pdis->hDC, xx, yy, fgClr)
                Else
                  SetPixel(pdis->hDC, xx, yy, bgClr)
                End If
              Next xx
            Next yy

            Dim As HBRUSH hbrBg = CreateSolidBrush(bgClr)
            Dim As RECT rL = Type(rc.left, rc.top, rc.left + 2, rc.bottom)
            Dim As RECT rT = Type(rc.left, rc.top, rc.right, rc.top + 2)
            Dim As RECT rR = Type(rc.right - 2, rc.top, rc.right, rc.bottom)
            Dim As RECT rB = Type(rc.left, rc.bottom - 2, rc.right, rc.bottom)
            FillRect(pdis->hDC, @rL, hbrBg)
            FillRect(pdis->hDC, @rT, hbrBg)
            FillRect(pdis->hDC, @rR, hbrBg)
            FillRect(pdis->hDC, @rB, hbrBg)
            DeleteObject(hbrBg)

            Dim As HPEN hBorderPen = CreatePen(PS_SOLID, 1, g_clrBorder)
            Dim As HPEN oldPen = Cast(HPEN, SelectObject(pdis->hDC, hBorderPen))
            Dim As HBRUSH oldBrush = Cast(HBRUSH, SelectObject(pdis->hDC, GetStockObject(NULL_BRUSH)))
            Rectangle(pdis->hDC, rc.left, rc.top, rc.right, rc.bottom)
            SelectObject(pdis->hDC, oldPen)
            SelectObject(pdis->hDC, oldBrush)
            DeleteObject(hBorderPen)
            Return lRes
          End If

          Dim As HBRUSH hbrColor = CreateSolidBrush(boxColor)
          FillRect(pdis->hDC, @rc, hbrColor)
          DeleteObject(hbrColor)

          Dim As HPEN hBorderPen = CreatePen(PS_SOLID, 1, g_clrBorder)
          Dim As HPEN oldPen = Cast(HPEN, SelectObject(pdis->hDC, hBorderPen))
          Dim As HBRUSH oldBrush = Cast(HBRUSH, SelectObject(pdis->hDC, GetStockObject(NULL_BRUSH)))
          Rectangle(pdis->hDC, rc.left, rc.top, rc.right, rc.bottom)

          Dim As Boolean isFocused = ((pdis->itemState And ODS_FOCUS) <> 0)
          Dim As Boolean isSelected = ((pdis->itemState And ODS_SELECTED) <> 0)

          If isFocused OrElse isSelected Then
            Dim As HPEN hSelPen = CreatePen(PS_SOLID, 1, &hFFFFFF)
            SelectObject(pdis->hDC, hSelPen)
            Rectangle(pdis->hDC, rc.left + 1, rc.top + 1, rc.right - 1, rc.bottom - 1)
            SelectObject(pdis->hDC, oldPen)
            DeleteObject(hSelPen)

            If isFocused Then
              Dim As RECT rcFocus = rc
              InflateRect(@rcFocus, -2, -2)
              DrawFocusRect(pdis->hDC, @rcFocus)
            End If
          End If

          SelectObject(pdis->hDC, oldPen)
          SelectObject(pdis->hDC, oldBrush)
          DeleteObject(hBorderPen)
          Return lRes
        End If

        If pdis->CtlType = ODT_COMBOBOX OrElse pdis->CtlType = ODT_LISTBOX Then
          Dim As Boolean isSel = ((pdis->itemState And ODS_SELECTED) <> 0)
          Dim As COLORREF bgColor = IIf(isSel, g_clrMenuHot, g_clrBg)
          Dim As HBRUSH hbr = CreateSolidBrush(bgColor)
          FillRect(pdis->hDC, @pdis->rcItem, hbr)
          DeleteObject(hbr)

          If pdis->itemID <> -1 Then
            Dim As LONG ctlStyle = GetWindowLongW(pdis->hwndItem, GWL_STYLE)
            Dim As Boolean hasStrings = False
            If pdis->CtlType = ODT_COMBOBOX Then
              If (ctlStyle And CBS_HASSTRINGS) <> 0 Then hasStrings = True
            Else
              If (ctlStyle And LBS_HASSTRINGS) <> 0 Then hasStrings = True
            End If

            If hasStrings Then
              Dim As WChar textBuf(512)
              textBuf(0) = 0
              If pdis->CtlType = ODT_COMBOBOX Then
                SendMessageW(pdis->hwndItem, CB_GETLBTEXT, pdis->itemID, Cast(LPARAM, @textBuf(0)))
              Else
                SendMessageW(pdis->hwndItem, LB_GETTEXT, pdis->itemID, Cast(LPARAM, @textBuf(0)))
              End If

              If lstrlenW(@textBuf(0)) > 0 Then
                SetBkMode(pdis->hDC, TRANSPARENT)
                SetTextColor(pdis->hDC, IIf(isSel, &hFFFFFF, &hE0E0E0))
                Dim As RECT rcText = pdis->rcItem
                rcText.left += 4
                DrawTextW(pdis->hDC, @textBuf(0), -1, @rcText, DT_LEFT Or DT_VCENTER Or DT_SINGLELINE)
              End If
            Else
              Return CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
            End If
          End If
          Return TRUE
        End If

      Case WM_NOTIFY
        Dim As NMHDR Ptr pnmh = Cast(NMHDR Ptr, lParam)
        Dim As WChar className(63)
        GetClassNameW(pnmh->hwndFrom, @className(0), 64)

        If lstrcmpiW(@className(0), WStr("SysListView32")) = 0 Then
          If pnmh->code = LVN_ITEMCHANGED Then
            RedrawWindow(pnmh->hwndFrom, NULL, NULL, RDW_INVALIDATE Or RDW_ERASE Or RDW_UPDATENOW)
          ElseIf pnmh->code = NM_CUSTOMDRAW Then
            Dim As LPNMLVCUSTOMDRAW plvcd = Cast(LPNMLVCUSTOMDRAW, lParam)

            If plvcd->nmcd.dwDrawStage = CDDS_POSTPAINT Then
              Dim As HDC hDC = plvcd->nmcd.hdc
              Dim As RECT rcClient
              GetClientRect(pnmh->hwndFrom, @rcClient)
              Dim As HPEN hPenGrid = CreatePen(PS_SOLID, 1, g_clrGrid)
              Dim As HPEN oldPen = Cast(HPEN, SelectObject(hDC, hPenGrid))

              Dim As HWND hwndHdr = Cast(HWND, SendMessageW(pnmh->hwndFrom, LVM_GETHEADER, 0, 0))
              If hwndHdr Then
                Dim As Integer colCount = SendMessageW(hwndHdr, HDM_GETITEMCOUNT, 0, 0)
                For i As Integer = 0 To colCount - 1
                  Dim As RECT rcCol
                  SendMessageW(hwndHdr, HDM_GETITEMRECT, i, Cast(LPARAM, @rcCol))
                  MoveToEx(hDC, rcCol.right - 1, 0, NULL)
                  LineTo(hDC, rcCol.right - 1, rcClient.bottom)
                Next
              End If

              Dim As Integer rowCount = SendMessageW(pnmh->hwndFrom, LVM_GETITEMCOUNT, 0, 0)
              Dim As Integer itemHeight = 0

              If rowCount > 0 Then
                Dim As RECT rcItem
                rcItem.left = LVIR_BOUNDS
                SendMessageW(pnmh->hwndFrom, LVM_GETITEMRECT, 0, Cast(LPARAM, @rcItem))
                itemHeight = rcItem.bottom - rcItem.top

                For i As Integer = 0 To rowCount - 1
                  rcItem.left = LVIR_BOUNDS
                  If SendMessageW(pnmh->hwndFrom, LVM_GETITEMRECT, i, Cast(LPARAM, @rcItem)) Then
                    MoveToEx(hDC, rcClient.left, rcItem.bottom - 1, NULL)
                    LineTo(hDC, rcClient.right, rcItem.bottom - 1)
                  End If
                Next

                If itemHeight > 0 Then
                  Dim As Integer y = rcItem.bottom - 1 + itemHeight
                  While y < rcClient.bottom
                    MoveToEx(hDC, rcClient.left, y, NULL)
                    LineTo(hDC, rcClient.right, y)
                    y += itemHeight
                  Wend
                End If
              End If

              SelectObject(hDC, oldPen)
              DeleteObject(hPenGrid)
              Return CDRF_DODEFAULT
            End If

            If plvcd->nmcd.dwDrawStage = CDDS_PREPAINT Then
              CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
              Return CDRF_NOTIFYITEMDRAW Or CDRF_NOTIFYPOSTPAINT
            End If

            If plvcd->nmcd.dwDrawStage = CDDS_ITEMPREPAINT Then
              CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
              Return CDRF_NOTIFYSUBITEMDRAW
            End If

            If plvcd->nmcd.dwDrawStage = (CDDS_ITEMPREPAINT Or CDDS_SUBITEM) Then
              SetWindowLongPtrW(hWnd, DWLP_MSGRESULT, 0)
              Dim As LRESULT dlgResult = CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
              Dim As LRESULT msgResult = GetWindowLongPtrW(hWnd, DWLP_MSGRESULT)

              If plvcd->iSubItem > 0 Then
                If msgResult <> 0 Then Return msgResult
                If dlgResult <> 0 Then Return dlgResult
                Return CDRF_DODEFAULT
              End If

              Dim As WINBOOL isSelected = ((plvcd->nmcd.uItemState And CDIS_SELECTED) <> 0)
              If isSelected Then
                plvcd->clrTextBk = CLR_NONE
              Else
                plvcd->clrTextBk = g_clrBgDeep
              End If
              plvcd->clrText = &hFFFFFF
              Return CDRF_NEWFONT
            End If
          End If
        End If

        Dim As LRESULT lRes = CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)

        If pnmh->code = TCN_SELCHANGE Then
          EnumChildWindows(hWnd, Cast(WNDENUMPROC, @EnumDlgChildProc), 0)
          EnumChildWindows(hWnd, Cast(WNDENUMPROC, @EnumInvalidatePageProc), 0)
        End If

        Return lRes

    End Select
  End If

  If uMsg = WM_DESTROY Then
    SetWindowLongPtrW(hWnd, GWLP_WNDPROC, Cast(LONG_PTR, oldProc))
    RemovePropW(hWnd, WStr("OldDlgProc"))
  End If

  Return CallWindowProcW(oldProc, hWnd, uMsg, wParam, lParam)
End Function

Sub HookDarkDialog(ByVal hWnd As HWND)
  If GetPropW(hWnd, WStr("OldDlgProc")) = NULL Then
    RefreshTitleBarThemeColor(hWnd, TRUE)
    Dim As WNDPROC oldProc = Cast(WNDPROC, SetWindowLongPtrW(hWnd, GWLP_WNDPROC, Cast(LONG_PTR, @DialogProcHook)))
    If oldProc <> NULL Then
      SetPropW(hWnd, WStr("OldDlgProc"), Cast(HANDLE, oldProc))
    End If
    EnumChildWindows(hWnd, Cast(WNDENUMPROC, @EnumDlgChildProc), 0)
    SetTimer(hWnd, 1001, 20, NULL)
  End If
End Sub

Function IsDockDialog(ByVal hWnd As HWND) As WINBOOL
  If GetParent(hWnd) <> hMainWndGlobal Then Return FALSE
  If (GetWindowLongW(hWnd, GWL_STYLE) And WS_CHILD) = 0 Then Return FALSE
  Dim As WChar className(63)
  GetClassNameW(hWnd, @className(0), 64)
  Return (lstrcmpiW(@className(0), WStr("#32770")) = 0)
End Function

Sub DialogWinEventProc(ByVal hWinEventHook As HWINEVENTHOOK, ByVal dwEvent As DWORD, ByVal hWnd As HWND, ByVal idObject As LONG, ByVal idChild As LONG, ByVal idEventThread As DWORD, ByVal dwmsEventTime As DWORD)
  If dwEvent = EVENT_OBJECT_SHOW AndAlso idObject = OBJID_WINDOW AndAlso bDarkModeActive Then
    If GetWindowThreadProcessId(hWnd, NULL) <> GetWindowThreadProcessId(hMainWndGlobal, NULL) OrElse IsDockDialog(hWnd) OrElse _
       GetPropW(GetParent(hWnd), WStr("OldDlgProc")) <> NULL Then
      Dim As WChar className(63)
      GetClassNameW(hWnd, @className(0), 64)
      If lstrcmpiW(@className(0), WStr("#32770")) = 0 Then
        HookDarkDialog(hWnd)
      End If
    End If
  End If
End Sub

Function CBTProc(ByVal nCode As Integer, ByVal wParam As WPARAM, ByVal lParam As LPARAM) As LRESULT
  If nCode = HCBT_CREATEWND AndAlso bDarkModeActive Then
    Dim As HWND hWnd = Cast(HWND, wParam)
    Dim As WChar className(63)
    GetClassNameW(hWnd, @className(0), 64)
    If lstrcmpiW(@className(0), WStr("#32768")) = 0 Then
      If GetPropW(hWnd, WStr("DarkPopupMenuHooked")) = NULL Then
        If _AllowDarkModeForWindow Then _AllowDarkModeForWindow(hWnd, TRUE)
        SetWindowSubclass(hWnd, @PopupMenuSubclassProc, 118, 0)
        SetPropW(hWnd, WStr("DarkPopupMenuHooked"), Cast(HANDLE, 1))
      End If
    End If
  End If

  If nCode = HCBT_ACTIVATE AndAlso bDarkModeActive Then
    Dim As HWND hWnd = Cast(HWND, wParam)
    Dim As WChar className(63)
    GetClassNameW(hWnd, @className(0), 64)
    If lstrcmpiW(@className(0), WStr("#32770")) = 0 Then
      HookDarkDialog(hWnd)
    End If
  End If
  Return CallNextHookEx(hHookCBT, nCode, wParam, lParam)
End Function
End Extern

Function EnumRedarkenControlsProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  Dim As WChar className(63)
  GetClassNameW(hWndChild, @className(0), 64)
  If lstrcmpiW(@className(0), WStr("SysTreeView32")) = 0 Then DarkenTreeView(hWndChild)
  If lstrcmpiW(@className(0), WStr("msctls_trackbar32")) = 0 Then DarkenTrackBar(hWndChild)
  If lstrcmpiW(@className(0), WStr("ComboBox")) = 0 Then
    DarkenComboBoxTheme(hWndChild)
    InvalidateRect(hWndChild, NULL, TRUE)
  End If
  Return TRUE
End Function

Function EnumHookDockProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  If IsDockDialog(hWndChild) Then
    If GetPropW(hWndChild, WStr("OldDlgProc")) <> NULL Then
      EnumChildWindows(hWndChild, Cast(WNDENUMPROC, @EnumRedarkenControlsProc), 0)
    Else
      HookDarkDialog(hWndChild)
    End If
  End If
  Return TRUE
End Function

Sub HookDialogs()
  If hHookCBT = NULL Then
    hHookCBT = SetWindowsHookExW(WH_CBT, Cast(HOOKPROC, @CBTProc), NULL, GetCurrentThreadId())
  End If
  If hHookDlgEvent = NULL Then
    hHookDlgEvent = SetWinEventHook(EVENT_OBJECT_SHOW, EVENT_OBJECT_SHOW, hInstanceGlobal, Cast(WINEVENTPROC, @DialogWinEventProc), GetCurrentProcessId(), 0, WINEVENT_INCONTEXT)
  End If
  EnumChildWindows(hMainWndGlobal, Cast(WNDENUMPROC, @EnumHookDockProc), 0)
End Sub

Function EnumRestoreDarkControlsProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  If GetPropW(hWndChild, WStr("DarkTvSaved")) <> NULL Then
    SendMessageW(hWndChild, TVM_SETBKCOLOR, 0, Cast(LPARAM, GetPropW(hWndChild, WStr("DarkTvBk"))))
    SendMessageW(hWndChild, TVM_SETTEXTCOLOR, 0, Cast(LPARAM, GetPropW(hWndChild, WStr("DarkTvText"))))
    SendMessageW(hWndChild, TVM_SETLINECOLOR, 0, Cast(LPARAM, GetPropW(hWndChild, WStr("DarkTvLine"))))
    If _AllowDarkModeForWindow Then
      _AllowDarkModeForWindow(hWndChild, FALSE)
    End If
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, NULL, NULL)
    End If
    RemovePropW(hWndChild, WStr("DarkTvBk"))
    RemovePropW(hWndChild, WStr("DarkTvText"))
    RemovePropW(hWndChild, WStr("DarkTvLine"))
    RemovePropW(hWndChild, WStr("DarkTvSaved"))
    InvalidateRect(hWndChild, NULL, TRUE)
  End If
  If GetPropW(hWndChild, WStr("DarkTrackBar")) <> NULL Then
    If _AllowDarkModeForWindow Then
      _AllowDarkModeForWindow(hWndChild, FALSE)
    End If
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, NULL, NULL)
    End If
    RemovePropW(hWndChild, WStr("DarkTrackBar"))
    InvalidateRect(hWndChild, NULL, TRUE)
  End If
  If GetPropW(hWndChild, WStr("DarkComboCfd")) <> NULL Then
    If _AllowDarkModeForWindow Then
      _AllowDarkModeForWindow(hWndChild, FALSE)
    End If
    If _SetWindowTheme Then
      _SetWindowTheme(hWndChild, NULL, NULL)
    End If
    RemovePropW(hWndChild, WStr("DarkComboCfd"))
    InvalidateRect(hWndChild, NULL, TRUE)
  End If
  Return TRUE
End Function

Function EnumRestoreDarkControlsTopProc stdcall(ByVal hWnd As HWND, ByVal lParam As LPARAM) As WINBOOL
  EnumChildWindows(hWnd, Cast(WNDENUMPROC, @EnumRestoreDarkControlsProc), 0)
  Return TRUE
End Function

Sub RestoreDarkControls()
  EnumThreadWindows(GetCurrentThreadId(), Cast(WNDENUMPROC, @EnumRestoreDarkControlsTopProc), 0)
End Sub

Sub UnhookDialogs()
  If hHookCBT <> NULL Then
    UnhookWindowsHookEx(hHookCBT)
    hHookCBT = NULL
  End If
  If hHookDlgEvent <> NULL Then
    UnhookWinEvent(hHookDlgEvent)
    hHookDlgEvent = NULL
  End If
End Sub