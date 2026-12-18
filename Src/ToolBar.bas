Declare Function EnumHookToolbarProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL

Function ToolbarSubclassProc(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM, ByVal uIdSubclass As UINT_PTR, ByVal dwRefData As DWORD_PTR) As LRESULT
  If uMsg = WM_NCDESTROY Then
    RemovePropW(hWnd, WStr("DarkToolbarHooked"))
    RemoveWindowSubclass(hWnd, @ToolbarSubclassProc, uIdSubclass)
    Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
  End If

  If bDarkModeActive Then
    Select Case uMsg
      Case WM_ERASEBKGND
        Dim As RECT rc
        GetClientRect(hWnd, @rc)
        FillRect(Cast(HDC, wParam), @rc, g_hbrDark)
        Return 1

      Case WM_NCPAINT, WM_NCACTIVATE
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        Dim As HDC hdc = GetWindowDC(hWnd)
        If hdc <> NULL Then
          Dim As RECT rcWin, rcCli
          GetWindowRect(hWnd, @rcWin)
          GetClientRect(hWnd, @rcCli)
          MapWindowPoints(hWnd, NULL, Cast(POINT Ptr, @rcCli), 2)

          Dim As Integer w = rcWin.right - rcWin.left
          Dim As Integer h = rcWin.bottom - rcWin.top
          Dim As Integer topH = rcCli.top - rcWin.top
          Dim As Integer leftW = rcCli.left - rcWin.left
          Dim As Integer rightX = rcCli.right - rcWin.left
          Dim As Integer botY = rcCli.bottom - rcWin.top

          If topH > 0 Then
            Dim As RECT rTop = Type(0, 0, w, topH)
            FillRect(hdc, @rTop, g_hbrDark)
          End If
          If botY < h Then
            Dim As RECT rBot = Type(0, botY, w, h)
            FillRect(hdc, @rBot, g_hbrDark)
          End If
          If leftW > 0 Then
            Dim As RECT rLeft = Type(0, 0, leftW, h)
            FillRect(hdc, @rLeft, g_hbrDark)
          End If
          If rightX < w Then
            Dim As RECT rRight = Type(rightX, 0, w, h)
            FillRect(hdc, @rRight, g_hbrDark)
          End If

          Dim As LONG style = GetWindowLongW(hWnd, GWL_STYLE)
          If (style And CCS_NODIVIDER) = 0 Then
            Dim As HPEN hPenDiv = CreatePen(PS_SOLID, 1, g_clrDivider)
            Dim As HPEN oldPen = Cast(HPEN, SelectObject(hdc, hPenDiv))
            If (style And &h03) = 3 Then
              MoveToEx(hdc, 0, h - 1, NULL)
              LineTo(hdc, w, h - 1)
            Else
              MoveToEx(hdc, 0, 0, NULL)
              LineTo(hdc, w, 0)
            End If
            SelectObject(hdc, oldPen)
            DeleteObject(hPenDiv)
          End If
          ReleaseDC(hWnd, hdc)
        End If
        Return lRes

      Case WM_PAINT
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        Dim As HDC hDC = GetDC(hWnd)
        If hDC <> NULL Then
          Dim As RECT rcBar
          GetClientRect(hWnd, @rcBar)
          Dim As LONG style = GetWindowLongW(hWnd, GWL_STYLE)
          Dim As Boolean isVert = ((style And CCS_VERT) <> 0)
          Dim As Integer btnCount = SendMessageW(hWnd, TB_BUTTONCOUNT, 0, 0)
          Dim As Integer minBtnTop = 9999
          Dim As Integer rowBottom = 0

          Dim As HPEN hPenSep = CreatePen(PS_SOLID, 1, g_clrDivider)
          Dim As HPEN oldPen = Cast(HPEN, SelectObject(hDC, hPenSep))

          For i As Integer = 0 To btnCount - 1
            Dim As TBBUTTON tbb
            If SendMessageW(hWnd, TB_GETBUTTON, i, Cast(LPARAM, @tbb)) <> 0 Then
              If (tbb.fsState And TBSTATE_HIDDEN) = 0 Then
                Dim As RECT rcItem
                If SendMessageW(hWnd, TB_GETITEMRECT, i, Cast(LPARAM, @rcItem)) <> 0 Then
                  If rcItem.top < minBtnTop Then
                    minBtnTop = rcItem.top
                  End If
                  If (tbb.fsStyle And TBSTYLE_SEP) <> 0 Then
                    FillRect(hDC, @rcItem, g_hbrDark)
                    If (tbb.fsState And TBSTATE_WRAP) <> 0 AndAlso Not isVert Then
                      Dim As Integer nextRowTop = 0
                      For j As Integer = i + 1 To btnCount - 1
                        Dim As TBBUTTON tbbNext
                        If SendMessageW(hWnd, TB_GETBUTTON, j, Cast(LPARAM, @tbbNext)) <> 0 Then
                          If (tbbNext.fsState And TBSTATE_HIDDEN) = 0 Then
                            Dim As RECT rcNext
                            If SendMessageW(hWnd, TB_GETITEMRECT, j, Cast(LPARAM, @rcNext)) <> 0 Then
                              If rcNext.top > rowBottom Then
                                nextRowTop = rcNext.top
                                Exit For
                              End If
                            End If
                          End If
                        End If
                      Next
                      If rowBottom > 0 AndAlso nextRowTop > rowBottom Then
                        Dim As RECT rcBreak = Type(rcBar.left, rowBottom, rcBar.right, nextRowTop)
                        FillRect(hDC, @rcBreak, g_hbrDark)
                        Dim As Integer midY = (rowBottom + nextRowTop) \ 2
                        MoveToEx(hDC, rcBar.left + 4, midY, NULL)
                        LineTo(hDC, rcBar.right - 4, midY)
                      End If
                      rowBottom = 0
                    ElseIf isVert Then
                      Dim As Integer midY = (rcItem.top + rcItem.bottom) \ 2
                      MoveToEx(hDC, rcItem.left + 2, midY, NULL)
                      LineTo(hDC, rcItem.right - 2, midY)
                    Else
                      Dim As Integer midX = (rcItem.left + rcItem.right) \ 2
                      MoveToEx(hDC, midX, rcItem.top + 3, NULL)
                      LineTo(hDC, midX, rcItem.bottom - 3)
                    End If
                  Else
                    If (tbb.fsState And TBSTATE_WRAP) <> 0 Then
                      rowBottom = 0
                    ElseIf rcItem.bottom > rowBottom Then
                      rowBottom = rcItem.bottom
                    End If
                  End If
                End If
              End If
            End If
          Next

          SelectObject(hDC, oldPen)
          DeleteObject(hPenSep)

          If (style And CCS_NODIVIDER) = 0 AndAlso minBtnTop >= 2 Then
            Dim As RECT rcTop = Type(rcBar.left, rcBar.top, rcBar.right, rcBar.top + 2)
            FillRect(hDC, @rcTop, g_hbrDark)
            Dim As HPEN hPenDiv = CreatePen(PS_SOLID, 1, g_clrDivider)
            Dim As HPEN oldPenDiv = Cast(HPEN, SelectObject(hDC, hPenDiv))
            MoveToEx(hDC, rcBar.left, rcBar.top, NULL)
            LineTo(hDC, rcBar.right, rcBar.top)
            SelectObject(hDC, oldPenDiv)
            DeleteObject(hPenDiv)
          End If

          ReleaseDC(hWnd, hDC)
        End If
        Return lRes
    End Select
  End If

  Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
End Function

Function GetToolbarIconBgKey() As COLORREF
  If (g_clrBg And 255) < &h20 Then Return &h202020
  Return g_clrBg
End Function

Function GetToolbarIconRect(ByVal rcBtn As RECT, ByVal isDropdown As Boolean) As RECT
  Dim As RECT rc = rcBtn
  InflateRect(@rc, -2, -2)
  If isDropdown Then rc.right -= 12
  Return rc
End Function

Sub LightenDarkToolbarIcon(ByVal hDC As HDC, ByVal rcBtn As RECT, ByVal btnBg As COLORREF, ByVal finalBg As COLORREF, ByVal isDisabled As Boolean, ByVal isDropdown As Boolean)
  Dim As RECT rc = GetToolbarIconRect(rcBtn, isDropdown)
  Dim As Integer w = rc.right - rc.left
  Dim As Integer h = rc.bottom - rc.top
  If w <= 0 OrElse h <= 0 Then Exit Sub

  Dim As HDC hdcMem = CreateCompatibleDC(hDC)
  Dim As BITMAPINFO bmi
  bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
  bmi.bmiHeader.biWidth = w
  bmi.bmiHeader.biHeight = -h
  bmi.bmiHeader.biPlanes = 1
  bmi.bmiHeader.biBitCount = 32
  bmi.bmiHeader.biCompression = BI_RGB
  Dim As Any Ptr pBits = NULL
  Dim As HBITMAP hbm = CreateDIBSection(hDC, @bmi, DIB_RGB_COLORS, @pBits, NULL, 0)
  If hdcMem = NULL OrElse hbm = NULL OrElse pBits = NULL Then
    If hbm <> NULL Then DeleteObject(hbm)
    If hdcMem <> NULL Then DeleteDC(hdcMem)
    Exit Sub
  End If
  Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hdcMem, hbm))
  BitBlt(hdcMem, 0, 0, w, h, hDC, rc.left, rc.top, SRCCOPY)
  GdiFlush()

  Dim As DWORD Ptr pxPtr = Cast(DWORD Ptr, pBits)
  Dim As Integer iconBgR = btnBg And 255
  Dim As Integer iconBgG = (btnBg Shr 8) And 255
  Dim As Integer iconBgB = (btnBg Shr 16) And 255
  Dim As Integer nonBgCount = 0
  Dim As Integer darkCount = 0

  For i As Integer = 0 To w * h - 1
    Dim As DWORD c = pxPtr[i]
    Dim As Integer r = (c Shr 16) And 255
    Dim As Integer g = (c Shr 8) And 255
    Dim As Integer b = c And 255
    If Abs(r - iconBgR) + Abs(g - iconBgG) + Abs(b - iconBgB) > 24 Then
      nonBgCount += 1
      If (r * 30 + g * 59 + b * 11) \ 100 < 80 Then darkCount += 1
    End If
  Next i

  Dim As Boolean isDarkIcon = (nonBgCount > 0 AndAlso darkCount * 2 >= nonBgCount)
  If isDarkIcon Then
    Dim As Integer target = IIf(isDisabled, &h80, &hD8)
    For i As Integer = 0 To w * h - 1
      Dim As DWORD c = pxPtr[i]
      Dim As Integer r = (c Shr 16) And 255
      Dim As Integer g = (c Shr 8) And 255
      Dim As Integer b = c And 255
      If Abs(r - iconBgR) + Abs(g - iconBgG) + Abs(b - iconBgB) > 24 Then
        Dim As Integer maxC = IIf(r > g, IIf(r > b, r, b), IIf(g > b, g, b))
        If maxC < target Then
          Dim As Integer d = target - maxC
          r = IIf(r + d > 255, 255, r + d)
          g = IIf(g + d > 255, 255, g + d)
          b = IIf(b + d > 255, 255, b + d)
          pxPtr[i] = (Cast(DWORD, r) Shl 16) Or (Cast(DWORD, g) Shl 8) Or Cast(DWORD, b)
        End If
      End If
    Next i
  End If

  If finalBg <> btnBg Then
    Dim As DWORD finalPx = ((finalBg And 255) Shl 16) Or (finalBg And &hFF00) Or ((finalBg Shr 16) And 255)
    For i As Integer = 0 To w * h - 1
      Dim As DWORD c = pxPtr[i]
      Dim As Integer r = (c Shr 16) And 255
      Dim As Integer g = (c Shr 8) And 255
      Dim As Integer b = c And 255
      If Abs(r - iconBgR) + Abs(g - iconBgG) + Abs(b - iconBgB) <= 24 Then pxPtr[i] = finalPx
    Next i
  End If

  If isDarkIcon OrElse finalBg <> btnBg Then
    BitBlt(hDC, rc.left, rc.top, w, h, hdcMem, 0, 0, SRCCOPY)
  End If

  SelectObject(hdcMem, ohbm)
  DeleteObject(hbm)
  DeleteDC(hdcMem)
End Sub

Function ToolbarBGSubclassProc(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM, ByVal uIdSubclass As UINT_PTR, ByVal dwRefData As DWORD_PTR) As LRESULT
  If uMsg = WM_NCDESTROY Then
    RemovePropW(hWnd, WStr("DarkToolbarHooked"))
    RemoveWindowSubclass(hWnd, @ToolbarBGSubclassProc, uIdSubclass)
    Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
  End If

  If bDarkModeActive Then
    Select Case uMsg
      Case WM_ERASEBKGND
        Dim As RECT rc
        GetClientRect(hWnd, @rc)
        FillRect(Cast(HDC, wParam), @rc, g_hbrDark)
        Return 1

      Case WM_PARENTNOTIFY
        If LOWORD(wParam) = WM_CREATE Then
          EnumChildWindows(hWnd, Cast(WNDENUMPROC, @EnumHookToolbarProc), 0)
        End If

      Case WM_SIZE
        EnumChildWindows(hWnd, Cast(WNDENUMPROC, @EnumHookToolbarProc), 0)

      Case WM_PAINT
        Dim As PAINTSTRUCT ps
        Dim As HDC hDC = BeginPaint(hWnd, @ps)
        FillRect(hDC, @ps.rcPaint, g_hbrDark)
        EndPaint(hWnd, @ps)
        Return 0

      Case WM_NOTIFY
        Dim As NMHDR Ptr pnmh = Cast(NMHDR Ptr, lParam)
        If pnmh <> NULL AndAlso pnmh->code = NM_CUSTOMDRAW Then
          Dim As WChar className(63)
          GetClassNameW(pnmh->hwndFrom, @className(0), 64)
          If lstrcmpiW(@className(0), WStr("ToolbarWindow32")) = 0 Then
            Dim As MY_NMTBCUSTOMDRAW Ptr ptbcd = Cast(MY_NMTBCUSTOMDRAW Ptr, lParam)
            If ptbcd->nmcd.dwDrawStage = CDDS_PREPAINT Then
              FillRect(ptbcd->nmcd.hdc, @ptbcd->nmcd.rc, g_hbrDark)
              Return CDRF_NOTIFYITEMDRAW Or CDRF_NOTIFYPOSTPAINT
            End If

            If ptbcd->nmcd.dwDrawStage = CDDS_POSTPAINT Then
              Dim As LONG style = GetWindowLongW(pnmh->hwndFrom, GWL_STYLE)
              If (style And CCS_NODIVIDER) = 0 Then
                Dim As RECT rcBar
                GetClientRect(pnmh->hwndFrom, @rcBar)
                Dim As RECT rcTop = Type(rcBar.left, rcBar.top, rcBar.right, rcBar.top + 2)
                FillRect(ptbcd->nmcd.hdc, @rcTop, g_hbrDark)
                Dim As HPEN hPenDiv = CreatePen(PS_SOLID, 1, g_clrDivider)
                Dim As HPEN oldPen = Cast(HPEN, SelectObject(ptbcd->nmcd.hdc, hPenDiv))
                MoveToEx(ptbcd->nmcd.hdc, rcBar.left, rcBar.top, NULL)
                LineTo(ptbcd->nmcd.hdc, rcBar.right, rcBar.top)
                SelectObject(ptbcd->nmcd.hdc, oldPen)
                DeleteObject(hPenDiv)
              End If
              Return CDRF_DODEFAULT
            End If

            If ptbcd->nmcd.dwDrawStage = CDDS_ITEMPREPAINT Then
              Dim As Integer idx = SendMessageW(pnmh->hwndFrom, TB_COMMANDTOINDEX, ptbcd->nmcd.dwItemSpec, 0)
              Dim As TBBUTTON tbb
              Dim As Boolean isSep = False
              Dim As Boolean isWrap = False
              Dim As Boolean isDropdown = False
              If idx >= 0 AndAlso SendMessageW(pnmh->hwndFrom, TB_GETBUTTON, idx, Cast(LPARAM, @tbb)) <> 0 Then
                isSep = ((tbb.fsStyle And TBSTYLE_SEP) <> 0)
                isWrap = ((tbb.fsState And TBSTATE_WRAP) <> 0)
                isDropdown = ((tbb.fsStyle And (BTNS_DROPDOWN Or BTNS_WHOLEDROPDOWN)) <> 0)
              End If

              If isSep Then
                FillRect(ptbcd->nmcd.hdc, @ptbcd->nmcd.rc, g_hbrDark)
                Dim As HPEN hPenSep = CreatePen(PS_SOLID, 1, g_clrDivider)
                Dim As HPEN oldPen = Cast(HPEN, SelectObject(ptbcd->nmcd.hdc, hPenSep))
                Dim As LONG style = GetWindowLongW(pnmh->hwndFrom, GWL_STYLE)
                If isWrap OrElse ((style And CCS_VERT) <> 0) Then
                  Dim As Integer midY = (ptbcd->nmcd.rc.top + ptbcd->nmcd.rc.bottom) \ 2
                  MoveToEx(ptbcd->nmcd.hdc, ptbcd->nmcd.rc.left + 2, midY, NULL)
                  LineTo(ptbcd->nmcd.hdc, ptbcd->nmcd.rc.right - 2, midY)
                Else
                  Dim As Integer midX = (ptbcd->nmcd.rc.left + ptbcd->nmcd.rc.right) \ 2
                  MoveToEx(ptbcd->nmcd.hdc, midX, ptbcd->nmcd.rc.top + 3, NULL)
                  LineTo(ptbcd->nmcd.hdc, midX, ptbcd->nmcd.rc.bottom - 3)
                End If
                SelectObject(ptbcd->nmcd.hdc, oldPen)
                DeleteObject(hPenSep)
                Return CDRF_SKIPDEFAULT
              End If

              Dim As UINT st = ptbcd->nmcd.uItemState
              Dim As Boolean isDisabled = ((st And CDIS_DISABLED) <> 0)
              Dim As Boolean isPressed = ((st And CDIS_SELECTED) <> 0)
              Dim As Boolean isChecked = ((st And CDIS_CHECKED) <> 0)
              Dim As Boolean isHot = ((st And CDIS_HOT) <> 0)

              FillRect(ptbcd->nmcd.hdc, @ptbcd->nmcd.rc, g_hbrDark)
              If isDisabled OrElse Not (isPressed OrElse isChecked OrElse isHot) Then
                If GetToolbarIconBgKey() <> g_clrBg Then
                  Dim As RECT rcKey = GetToolbarIconRect(ptbcd->nmcd.rc, isDropdown)
                  Dim As HBRUSH hbrKey = CreateSolidBrush(GetToolbarIconBgKey())
                  FillRect(ptbcd->nmcd.hdc, @rcKey, hbrKey)
                  DeleteObject(hbrKey)
                End If
              End If

              If Not isDisabled AndAlso (isPressed OrElse isChecked OrElse isHot) Then
                Dim As COLORREF btnBg = g_clrBtnHover
                Dim As COLORREF btnBorder = g_clrBorderLight
                If isPressed Then
                  btnBg = g_clrBtnPressed
                  btnBorder = g_clrBorderLight
                ElseIf isChecked AndAlso isHot Then
                  btnBg = g_clrMenuHot
                  btnBorder = g_clrBorderLight
                ElseIf isChecked Then
                  btnBg = g_clrBtnBg
                  btnBorder = g_clrBorder
                End If
                Dim As RECT rcBtn = ptbcd->nmcd.rc
                InflateRect(@rcBtn, -1, -1)
                Dim As HBRUSH hbrBtn = CreateSolidBrush(btnBg)
                FillRect(ptbcd->nmcd.hdc, @rcBtn, hbrBtn)
                DeleteObject(hbrBtn)

                Dim As HPEN hPenB = CreatePen(PS_SOLID, 1, btnBorder)
                Dim As HPEN oldPenB = Cast(HPEN, SelectObject(ptbcd->nmcd.hdc, hPenB))
                Dim As HBRUSH oldBrB = Cast(HBRUSH, SelectObject(ptbcd->nmcd.hdc, GetStockObject(NULL_BRUSH)))
                Rectangle(ptbcd->nmcd.hdc, rcBtn.left, rcBtn.top, rcBtn.right, rcBtn.bottom)
                SelectObject(ptbcd->nmcd.hdc, oldPenB)
                SelectObject(ptbcd->nmcd.hdc, oldBrB)
                DeleteObject(hPenB)
              End If

              ptbcd->clrText = IIf(isDisabled, &h777777, &hE0E0E0)
              ptbcd->clrTextHighlight = &hFFFFFF
              ptbcd->clrBtnFace = g_clrBg
              ptbcd->clrBtnHighlight = g_clrBorder
              ptbcd->clrHighlightHotTrack = g_clrBtnHover
              ptbcd->nStringBkMode = TRANSPARENT
              ptbcd->nHLStringBkMode = TRANSPARENT

              Return TBCDRF_NOEDGES Or TBCDRF_NOBACKGROUND Or TBCDRF_NOETCHEDEFFECT Or TBCDRF_USECDCOLORS Or CDRF_NOTIFYPOSTPAINT
            End If

            If ptbcd->nmcd.dwDrawStage = CDDS_ITEMPOSTPAINT Then
              Dim As UINT st = ptbcd->nmcd.uItemState
              Dim As Boolean isDisabled = ((st And CDIS_DISABLED) <> 0)
              Dim As Boolean isPressed = ((st And CDIS_SELECTED) <> 0)
              Dim As Boolean isChecked = ((st And CDIS_CHECKED) <> 0)
              Dim As Boolean isHot = ((st And CDIS_HOT) <> 0)

              Dim As COLORREF btnBg = g_clrBg
              If Not isDisabled Then
                If isPressed Then
                  btnBg = g_clrBtnPressed
                ElseIf isChecked AndAlso isHot Then
                  btnBg = g_clrMenuHot
                ElseIf isChecked Then
                  btnBg = g_clrBtnBg
                ElseIf isHot Then
                  btnBg = g_clrBtnHover
                End If
              End If

              Dim As Integer idx = SendMessageW(pnmh->hwndFrom, TB_COMMANDTOINDEX, ptbcd->nmcd.dwItemSpec, 0)
              Dim As TBBUTTON tbb
              Dim As Boolean isDropdown = False
              If idx >= 0 AndAlso SendMessageW(pnmh->hwndFrom, TB_GETBUTTON, idx, Cast(LPARAM, @tbb)) <> 0 Then
                isDropdown = ((tbb.fsStyle And (BTNS_DROPDOWN Or BTNS_WHOLEDROPDOWN)) <> 0)
              End If

              If btnBg = g_clrBg Then
                LightenDarkToolbarIcon(ptbcd->nmcd.hdc, ptbcd->nmcd.rc, GetToolbarIconBgKey(), g_clrBg, isDisabled, isDropdown)
              Else
                LightenDarkToolbarIcon(ptbcd->nmcd.hdc, ptbcd->nmcd.rc, btnBg, btnBg, isDisabled, isDropdown)
              End If

              Dim As RECT rcArrow = ptbcd->nmcd.rc
              If isDropdown AndAlso (rcArrow.right - rcArrow.left) > 16 Then
                rcArrow.left = rcArrow.right - 12
                rcArrow.right -= 2
                rcArrow.top += 2
                rcArrow.bottom -= 2
                Dim As HBRUSH hbrAr = CreateSolidBrush(btnBg)
                FillRect(ptbcd->nmcd.hdc, @rcArrow, hbrAr)
                DeleteObject(hbrAr)

                Dim As COLORREF arrowClr = IIf(isDisabled, &h777777, &hE0E0E0)
                Dim As HPEN hPenAr = CreatePen(PS_SOLID, 1, arrowClr)
                Dim As HPEN oldPenAr = Cast(HPEN, SelectObject(ptbcd->nmcd.hdc, hPenAr))
                Dim As Integer cx = (rcArrow.left + rcArrow.right) \ 2
                Dim As Integer cy = (rcArrow.top + rcArrow.bottom) \ 2
                MoveToEx(ptbcd->nmcd.hdc, cx - 2, cy - 1, NULL)
                LineTo(ptbcd->nmcd.hdc, cx + 3, cy - 1)
                MoveToEx(ptbcd->nmcd.hdc, cx - 1, cy, NULL)
                LineTo(ptbcd->nmcd.hdc, cx + 2, cy)
                SetPixel(ptbcd->nmcd.hdc, cx, cy + 1, arrowClr)
                SelectObject(ptbcd->nmcd.hdc, oldPenAr)
                DeleteObject(hPenAr)
              End If
              Return CDRF_DODEFAULT
            End If
          End If
        End If
    End Select
  End If

  Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
End Function

Function EnumHookToolbarProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  Dim As WChar className(63)
  GetClassNameW(hWndChild, @className(0), 64)

  If lstrcmpiW(@className(0), WStr("ToolbarBG")) = 0 Then
    If GetPropW(hWndChild, WStr("DarkToolbarHooked")) = NULL Then
      SetWindowSubclass(hWndChild, @ToolbarBGSubclassProc, 116, 0)
      SetPropW(hWndChild, WStr("DarkToolbarHooked"), Cast(HANDLE, 1))
      InvalidateRect(hWndChild, NULL, TRUE)
    End If
  ElseIf lstrcmpiW(@className(0), WStr("ToolbarWindow32")) = 0 Then
    Dim As HWND hParent = GetParent(hWndChild)
    If hParent <> NULL Then
      Dim As WChar parentCls(63)
      GetClassNameW(hParent, @parentCls(0), 64)
      If lstrcmpiW(@parentCls(0), WStr("ToolbarBG")) = 0 Then
        If GetPropW(hWndChild, WStr("DarkToolbarHooked")) = NULL Then
          If _SetWindowTheme Then
            _SetWindowTheme(hWndChild, WStr(""), WStr(""))
          End If
          SetWindowSubclass(hWndChild, @ToolbarSubclassProc, 117, 0)
          SetPropW(hWndChild, WStr("DarkToolbarHooked"), Cast(HANDLE, 1))
          RedrawWindow(hWndChild, NULL, NULL, RDW_FRAME Or RDW_INVALIDATE Or RDW_ERASE)
        End If
      End If
    End If
  End If

  Return TRUE
End Function

Sub HookToolbars(ByVal hWndMain As HWND)
  If hWndMain <> NULL Then
    EnumChildWindows(hWndMain, Cast(WNDENUMPROC, @EnumHookToolbarProc), 0)
  End If
End Sub

Function EnumUnhookToolbarProc stdcall(ByVal hWndChild As HWND, ByVal lParam As LPARAM) As WINBOOL
  If GetPropW(hWndChild, WStr("DarkToolbarHooked")) <> NULL Then
    Dim As WINBOOL bRedraw = Cast(WINBOOL, lParam)
    Dim As WChar className(63)
    GetClassNameW(hWndChild, @className(0), 64)
    If lstrcmpiW(@className(0), WStr("ToolbarBG")) = 0 Then
      RemoveWindowSubclass(hWndChild, @ToolbarBGSubclassProc, 116)
    ElseIf lstrcmpiW(@className(0), WStr("ToolbarWindow32")) = 0 Then
      RemoveWindowSubclass(hWndChild, @ToolbarSubclassProc, 117)
      If bRedraw AndAlso _SetWindowTheme <> NULL Then
        _SetWindowTheme(hWndChild, NULL, NULL)
      End If
    End If
    RemovePropW(hWndChild, WStr("DarkToolbarHooked"))
    If bRedraw Then
      RedrawWindow(hWndChild, NULL, NULL, RDW_FRAME Or RDW_INVALIDATE Or RDW_ERASE)
    End If
  End If
  Return TRUE
End Function

Sub UnhookToolbars(ByVal hWndMain As HWND, ByVal bRedraw As WINBOOL)
  If hWndMain <> NULL Then
    EnumChildWindows(hWndMain, Cast(WNDENUMPROC, @EnumUnhookToolbarProc), Cast(LPARAM, bRedraw))
  End If
End Sub