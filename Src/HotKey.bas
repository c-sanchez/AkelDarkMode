Sub DarkenHotKeyClient(ByVal hWnd As HWND)
  Dim As RECT rc
  GetClientRect(hWnd, @rc)
  Dim As Integer w = rc.right - rc.left
  Dim As Integer h = rc.bottom - rc.top
  If w <= 0 OrElse h <= 0 Then Exit Sub

  Dim As HDC hDC = GetDC(hWnd)
  If hDC = NULL Then Exit Sub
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
  If hbm <> NULL AndAlso pBits <> NULL Then
    Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hdcMem, hbm))
    BitBlt(hdcMem, 0, 0, w, h, hDC, 0, 0, SRCCOPY)
    GdiFlush()

    Dim As Integer tBgR = g_clrBg And 255
    Dim As Integer tBgG = (g_clrBg Shr 8) And 255
    Dim As Integer tBgB = (g_clrBg Shr 16) And 255
    Dim As DWORD Ptr pxPtr = Cast(DWORD Ptr, pBits)
    For i As Integer = 0 To w * h - 1
      Dim As DWORD c = pxPtr[i] And &h00FFFFFF
      Dim As Integer r = (c Shr 16) And 255
      Dim As Integer g = (c Shr 8) And 255
      Dim As Integer b = c And 255
      Dim As Integer nr = tBgR + ((255 - r) * (224 - tBgR)) \ 255
      Dim As Integer ng = tBgG + ((255 - g) * (224 - tBgG)) \ 255
      Dim As Integer nb = tBgB + ((255 - b) * (224 - tBgB)) \ 255
      pxPtr[i] = (Cast(DWORD, nr) Shl 16) Or (Cast(DWORD, ng) Shl 8) Or Cast(DWORD, nb)
    Next

    BitBlt(hDC, 0, 0, w, h, hdcMem, 0, 0, SRCCOPY)
    SelectObject(hdcMem, ohbm)
    DeleteObject(hbm)
  End If
  DeleteDC(hdcMem)
  ReleaseDC(hWnd, hDC)
End Sub

Function HotKeySubclassProc(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM, ByVal uIdSubclass As UINT_PTR, ByVal dwRefData As DWORD_PTR) As LRESULT
  If uMsg = WM_NCDESTROY Then
    RemoveWindowSubclass(hWnd, @HotKeySubclassProc, uIdSubclass)
    Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
  End If

  If bDarkModeActive Then
    Select Case uMsg
      Case WM_PAINT
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        HideCaret(hWnd)
        DarkenHotKeyClient(hWnd)
        ShowCaret(hWnd)
        Return lRes
    End Select
  End If
  Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
End Function