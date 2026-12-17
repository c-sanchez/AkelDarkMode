Declare Sub SwitchDarkModeVariant(ByVal hWnd As HWND, ByVal amoled As WINBOOL)
Declare Sub UpdateDarkModeMenuChecks()

Function IsMenuBgPixel(ByVal c As DWORD, ByVal nBgR As Integer, ByVal nBgG As Integer, ByVal nBgB As Integer) As Boolean
  Dim As Integer r = (c Shr 16) And 255
  Dim As Integer g = (c Shr 8) And 255
  Dim As Integer b = c And 255
  If r = nBgR AndAlso g = nBgG AndAlso b = nBgB Then Return True
  Dim As Integer dr = Abs(r - nBgR)
  Dim As Integer dg = Abs(g - nBgG)
  Dim As Integer db = Abs(b - nBgB)
  If dr <= 18 AndAlso dg <= 18 AndAlso db <= 18 Then
    Dim As Integer maxC = IIf(r > g, IIf(r > b, r, b), IIf(g > b, g, b))
    Dim As Integer minC = IIf(r < g, IIf(r < b, r, b), IIf(g < b, g, b))
    If (maxC - minC) <= 12 Then Return True
  End If
  Return False
End Function

Function HandleDarkOwnerDrawMenuItem(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM, ByVal origProc As WNDPROC, ByVal useDefSubclass As Boolean) As LRESULT
  Dim As DRAWITEMSTRUCT Ptr pdis = Cast(DRAWITEMSTRUCT Ptr, lParam)
  If pdis = NULL Then
    If useDefSubclass Then Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
    Return CallWindowProcW(origProc, hWnd, uMsg, wParam, lParam)
  End If

  Dim As MENUITEMINFOW mii
  mii.cbSize = SizeOf(MENUITEMINFOW)
  mii.fMask = MIIM_FTYPE Or MIIM_SUBMENU
  Dim As Boolean isSep = False
  Dim As Boolean hasSubMenu = False
  If pdis->hwndItem <> NULL AndAlso GetMenuItemInfoW(Cast(HMENU, pdis->hwndItem), pdis->itemID, FALSE, @mii) <> 0 Then
    If (mii.fType And MFT_SEPARATOR) <> 0 Then isSep = True
    If mii.hSubMenu <> NULL Then hasSubMenu = True
  End If

  Dim As Integer w = pdis->rcItem.right - pdis->rcItem.left
  Dim As Integer h = pdis->rcItem.bottom - pdis->rcItem.top

  If isSep OrElse h <= 12 Then
    FillRect(pdis->hDC, @pdis->rcItem, g_hbrDark)
    Dim As Integer cy = (pdis->rcItem.top + pdis->rcItem.bottom) \ 2
    Dim As HPEN hPenSep = CreatePen(PS_SOLID, 1, g_clrBorder)
    Dim As HPEN oldPen = Cast(HPEN, SelectObject(pdis->hDC, hPenSep))
    MoveToEx(pdis->hDC, pdis->rcItem.left + 4, cy, NULL)
    LineTo(pdis->hDC, pdis->rcItem.right - 4, cy)
    SelectObject(pdis->hDC, oldPen)
    DeleteObject(hPenSep)
    Return 1
  End If

  If w <= 0 OrElse h <= 0 Then
    If useDefSubclass Then Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
    Return CallWindowProcW(origProc, hWnd, uMsg, wParam, lParam)
  End If

  Dim As HDC origDC = pdis->hDC
  Dim As RECT origRc = pdis->rcItem
  Dim As UINT origState = pdis->itemState

  Dim As HDC hMemDC = CreateCompatibleDC(origDC)
  Dim As BITMAPINFO bmi
  bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
  bmi.bmiHeader.biWidth = w
  bmi.bmiHeader.biHeight = -h
  bmi.bmiHeader.biPlanes = 1
  bmi.bmiHeader.biBitCount = 32
  bmi.bmiHeader.biCompression = BI_RGB

  Dim As Any Ptr pBits = NULL
  Dim As HBITMAP hbm = CreateDIBSection(origDC, @bmi, DIB_RGB_COLORS, @pBits, NULL, 0)
  If hMemDC = NULL OrElse hbm = NULL OrElse pBits = NULL Then
    If hbm <> NULL Then DeleteObject(hbm)
    If hMemDC <> NULL Then DeleteDC(hMemDC)
    If useDefSubclass Then Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
    Return CallWindowProcW(origProc, hWnd, uMsg, wParam, lParam)
  End If

  Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hMemDC, hbm))

  pdis->hDC = hMemDC
  pdis->rcItem.left = 0
  pdis->rcItem.top = 0
  pdis->rcItem.right = w
  pdis->rcItem.bottom = h
  pdis->itemState = origState And (Not ODS_SELECTED)

  Dim As LRESULT lRes
  If useDefSubclass Then
    lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
  Else
    lRes = CallWindowProcW(origProc, hWnd, uMsg, wParam, lParam)
  End If

  pdis->hDC = origDC
  pdis->rcItem = origRc
  pdis->itemState = origState

  If lRes = 0 Then
    SelectObject(hMemDC, ohbm)
    DeleteObject(hbm)
    DeleteDC(hMemDC)
    Return 0
  End If

  GdiFlush()

  Dim As DWORD Ptr pxPtr = Cast(DWORD Ptr, pBits)
  Dim As DWORD bgPx = pxPtr[0] And &h00FFFFFF
  Dim As Integer nBgR = (bgPx Shr 16) And 255
  Dim As Integer nBgG = (bgPx Shr 8) And 255
  Dim As Integer nBgB = bgPx And 255

  If nBgR >= 64 AndAlso nBgG >= 64 AndAlso nBgB >= 64 Then
    Dim As Boolean isSelected = ((origState And ODS_SELECTED) <> 0)
    Dim As DWORD targetBg = IIf(isSelected, g_clrMenuHot, g_clrBg)
    Dim As Integer tBgR = targetBg And 255
    Dim As Integer tFgR = IIf(isSelected, 255, 224)

    Dim As Integer maxScanX = IIf(w - 1 < h + 12, w - 1, h + 12)
    Dim As Integer firstNonBgX = -1
    For x As Integer = 0 To maxScanX
      Dim As Boolean colHasContent = False
      For y As Integer = 0 To h - 1
        If (pxPtr[y * w + x] And &h00FFFFFF) <> bgPx Then
          colHasContent = True
          Exit For
        End If
      Next y
      If colHasContent Then
        firstNonBgX = x
        Exit For
      End If
    Next x

    Dim As Integer iconZoneEnd = w
    If firstNonBgX = -1 Then
      iconZoneEnd = w
    ElseIf firstNonBgX >= GetSystemMetrics(SM_CXMENUCHECK) Then
      iconZoneEnd = firstNonBgX
    Else
      Dim As Integer minIconW = IIf(h - 8 > 12, h - 8, 12)
      Dim As Integer searchStart = firstNonBgX + minIconW
      Dim As Integer emptyRun = 0
      Dim As Integer foundEnd = -1
      If searchStart < maxScanX Then
        For x As Integer = searchStart To maxScanX
          Dim As Boolean colEmpty = True
          For y As Integer = 0 To h - 1
            If (pxPtr[y * w + x] And &h00FFFFFF) <> bgPx Then
              colEmpty = False
              Exit For
            End If
          Next y
          If colEmpty Then
            emptyRun += 1
          Else
            If emptyRun >= 2 Then
              foundEnd = x
              Exit For
            End If
            emptyRun = 0
          End If
        Next x
        If foundEnd = -1 AndAlso emptyRun >= 2 Then
          foundEnd = maxScanX + 1
        End If
      End If
      If foundEnd <> -1 Then
        iconZoneEnd = foundEnd
      Else
        iconZoneEnd = IIf(firstNonBgX + h - 4 < w, firstNonBgX + h - 4, w)
      End If
    End If

    If iconZoneEnd > 0 Then
      Dim As Integer zoneCount = iconZoneEnd * h
      Dim As UByte visited()
      ReDim visited(0 To zoneCount - 1)
      Dim As Integer qX()
      ReDim qX(0 To zoneCount - 1)
      Dim As Integer qY()
      ReDim qY(0 To zoneCount - 1)
      Dim As Integer qHead = 0
      Dim As Integer qTail = 0

      For x As Integer = 0 To iconZoneEnd - 1
        If visited(x) = 0 AndAlso IsMenuBgPixel(pxPtr[x] And &h00FFFFFF, nBgR, nBgG, nBgB) Then
          visited(x) = 1
          qX(qTail) = x
          qY(qTail) = 0
          qTail += 1
        End If
        If h > 1 Then
          Dim As Integer bIdx = (h - 1) * iconZoneEnd + x
          If visited(bIdx) = 0 AndAlso IsMenuBgPixel(pxPtr[(h - 1) * w + x] And &h00FFFFFF, nBgR, nBgG, nBgB) Then
            visited(bIdx) = 1
            qX(qTail) = x
            qY(qTail) = h - 1
            qTail += 1
          End If
        End If
      Next x

      For y As Integer = 1 To h - 2
        Dim As Integer lIdx = y * iconZoneEnd
        If visited(lIdx) = 0 AndAlso IsMenuBgPixel(pxPtr[y * w] And &h00FFFFFF, nBgR, nBgG, nBgB) Then
          visited(lIdx) = 1
          qX(qTail) = 0
          qY(qTail) = y
          qTail += 1
        End If
        If iconZoneEnd > 1 Then
          Dim As Integer rIdx = y * iconZoneEnd + (iconZoneEnd - 1)
          If visited(rIdx) = 0 AndAlso IsMenuBgPixel(pxPtr[y * w + (iconZoneEnd - 1)] And &h00FFFFFF, nBgR, nBgG, nBgB) Then
            visited(rIdx) = 1
            qX(qTail) = iconZoneEnd - 1
            qY(qTail) = y
            qTail += 1
          End If
        End If
      Next y

      While qHead < qTail
        Dim As Integer cx = qX(qHead)
        Dim As Integer cy = qY(qHead)
        qHead += 1

        pxPtr[cy * w + cx] = targetBg

        If cx > 0 Then
          Dim As Integer ni = cy * iconZoneEnd + (cx - 1)
          If visited(ni) = 0 AndAlso IsMenuBgPixel(pxPtr[cy * w + (cx - 1)] And &h00FFFFFF, nBgR, nBgG, nBgB) Then
            visited(ni) = 1
            qX(qTail) = cx - 1
            qY(qTail) = cy
            qTail += 1
          End If
        End If
        If cx < iconZoneEnd - 1 Then
          Dim As Integer ni = cy * iconZoneEnd + (cx + 1)
          If visited(ni) = 0 AndAlso IsMenuBgPixel(pxPtr[cy * w + (cx + 1)] And &h00FFFFFF, nBgR, nBgG, nBgB) Then
            visited(ni) = 1
            qX(qTail) = cx + 1
            qY(qTail) = cy
            qTail += 1
          End If
        End If
        If cy > 0 Then
          Dim As Integer ni = (cy - 1) * iconZoneEnd + cx
          If visited(ni) = 0 AndAlso IsMenuBgPixel(pxPtr[(cy - 1) * w + cx] And &h00FFFFFF, nBgR, nBgG, nBgB) Then
            visited(ni) = 1
            qX(qTail) = cx
            qY(qTail) = cy - 1
            qTail += 1
          End If
        End If
        If cy < h - 1 Then
          Dim As Integer ni = (cy + 1) * iconZoneEnd + cx
          If visited(ni) = 0 AndAlso IsMenuBgPixel(pxPtr[(cy + 1) * w + cx] And &h00FFFFFF, nBgR, nBgG, nBgB) Then
            visited(ni) = 1
            qX(qTail) = cx
            qY(qTail) = cy + 1
            qTail += 1
          End If
        End If
      Wend
    End If

    Dim As Integer fgSpan = tFgR - tBgR
    For y As Integer = 0 To h - 1
      Dim As Integer rowOff = y * w
      For x As Integer = iconZoneEnd To w - 1
        Dim As DWORD c = pxPtr[rowOff + x] And &h00FFFFFF
        If c = bgPx Then
          pxPtr[rowOff + x] = targetBg
        Else
          Dim As Integer r = (c Shr 16) And 255
          Dim As Integer g = (c Shr 8) And 255
          Dim As Integer b = c And 255
          Dim As Integer nr, ng, nb
          If r > nBgR AndAlso g > nBgG AndAlso b > nBgB Then
            nr = tBgR + ((r - nBgR) * (255 - tBgR)) \ (255 - nBgR)
            ng = tBgR + ((g - nBgG) * (255 - tBgR)) \ (255 - nBgG)
            nb = tBgR + ((b - nBgB) * (255 - tBgR)) \ (255 - nBgB)
          Else
            nr = tBgR + ((nBgR - r) * fgSpan) \ nBgR
            ng = tBgR + ((nBgG - g) * fgSpan) \ nBgG
            nb = tBgR + ((nBgB - b) * fgSpan) \ nBgB
          End If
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
          pxPtr[rowOff + x] = (Cast(DWORD, nr) Shl 16) Or (Cast(DWORD, ng) Shl 8) Or Cast(DWORD, nb)
        End If
      Next x
    Next y
  End If

  BitBlt(origDC, origRc.left, origRc.top, w, h, hMemDC, 0, 0, SRCCOPY)

  If hasSubMenu Then
    Dim As Integer exclLeft = origRc.right - h
    If exclLeft < origRc.left Then exclLeft = origRc.left
    ExcludeClipRect(origDC, exclLeft, origRc.top, origRc.right, origRc.bottom)
  End If

  SelectObject(hMemDC, ohbm)
  DeleteObject(hbm)
  DeleteDC(hMemDC)
  Return lRes
End Function

Sub RemapPopupBitsToAmoled(ByVal pxPtr As DWORD Ptr, ByVal w As Integer, ByVal h As Integer)
  If pxPtr = NULL OrElse w <= 2 OrElse h <= 0 Then Exit Sub
  Dim As Integer tHotR = g_clrMenuHot And 255
  Dim As Integer hotSpan = 255 - tHotR

  For y As Integer = 0 To h - 1
    Dim As Integer rowOff = y * w
    Dim As DWORD rowBg = pxPtr[rowOff + w - 2] And &h00FFFFFF

    If rowBg = &h00000000 OrElse rowBg = g_clrMenuHot Then Continue For

    Dim As Integer rowR = (rowBg Shr 16) And 255
    Dim As Integer rowG = (rowBg Shr 8) And 255
    Dim As Integer rowB = rowBg And 255
    If Abs(rowR - rowG) > 6 OrElse Abs(rowG - rowB) > 6 Then Continue For

    If rowR >= 38 AndAlso rowR <= 54 Then
      Dim As Integer spanR = 255 - rowR
      Dim As Integer spanG = 255 - rowG
      Dim As Integer spanB = 255 - rowB
      If spanR < 1 Then spanR = 1
      If spanG < 1 Then spanG = 1
      If spanB < 1 Then spanB = 1
      For x As Integer = 0 To w - 1
        Dim As DWORD c = pxPtr[rowOff + x] And &h00FFFFFF
        If c = rowBg Then
          pxPtr[rowOff + x] = &h00000000
        Else
          Dim As Integer r = (c Shr 16) And 255
          Dim As Integer g = (c Shr 8) And 255
          Dim As Integer b = c And 255
          Dim As Integer maxC = IIf(r > g, IIf(r > b, r, b), IIf(g > b, g, b))
          Dim As Integer minC = IIf(r < g, IIf(r < b, r, b), IIf(g < b, g, b))
          If (maxC - minC) <= 28 Then
            Dim As Integer nr = ((r - rowR) * 255) \ spanR
            Dim As Integer ng = ((g - rowG) * 255) \ spanG
            Dim As Integer nb = ((b - rowB) * 255) \ spanB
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
            pxPtr[rowOff + x] = (Cast(DWORD, nr) Shl 16) Or (Cast(DWORD, ng) Shl 8) Or Cast(DWORD, nb)
          End If
        End If
      Next x
    ElseIf rowR >= 55 AndAlso rowR <= 85 Then
      Dim As Integer spanR = 255 - rowR
      Dim As Integer spanG = 255 - rowG
      Dim As Integer spanB = 255 - rowB
      If spanR < 1 Then spanR = 1
      If spanG < 1 Then spanG = 1
      If spanB < 1 Then spanB = 1
      For x As Integer = 0 To w - 1
        Dim As DWORD c = pxPtr[rowOff + x] And &h00FFFFFF
        If c = rowBg Then
          pxPtr[rowOff + x] = g_clrMenuHot
        Else
          Dim As Integer r = (c Shr 16) And 255
          Dim As Integer g = (c Shr 8) And 255
          Dim As Integer b = c And 255
          Dim As Integer maxC = IIf(r > g, IIf(r > b, r, b), IIf(g > b, g, b))
          Dim As Integer minC = IIf(r < g, IIf(r < b, r, b), IIf(g < b, g, b))
          If (maxC - minC) <= 28 Then
            Dim As Integer nr
            Dim As Integer ng
            Dim As Integer nb
            If r >= rowR Then
              nr = tHotR + ((r - rowR) * hotSpan) \ spanR
            Else
              nr = (r * tHotR) \ rowR
            End If
            If g >= rowG Then
              ng = tHotR + ((g - rowG) * hotSpan) \ spanG
            Else
              ng = (g * tHotR) \ rowG
            End If
            If b >= rowB Then
              nb = tHotR + ((b - rowB) * hotSpan) \ spanB
            Else
              nb = (b * tHotR) \ rowB
            End If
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
            pxPtr[rowOff + x] = (Cast(DWORD, nr) Shl 16) Or (Cast(DWORD, ng) Shl 8) Or Cast(DWORD, nb)
          End If
        End If
      Next x
    ElseIf rowR >= 180 Then
      For x As Integer = 0 To w - 1
        Dim As DWORD c = pxPtr[rowOff + x] And &h00FFFFFF
        If c = rowBg Then
          pxPtr[rowOff + x] = &h00000000
        Else
          Dim As Integer r = (c Shr 16) And 255
          Dim As Integer g = (c Shr 8) And 255
          Dim As Integer b = c And 255
          Dim As Integer maxC = IIf(r > g, IIf(r > b, r, b), IIf(g > b, g, b))
          Dim As Integer minC = IIf(r < g, IIf(r < b, r, b), IIf(g < b, g, b))
          If (maxC - minC) <= 28 Then
            Dim As Integer nr = ((rowR - r) * 224) \ rowR
            Dim As Integer ng = ((rowG - g) * 224) \ rowG
            Dim As Integer nb = ((rowB - b) * 224) \ rowB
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
            pxPtr[rowOff + x] = (Cast(DWORD, nr) Shl 16) Or (Cast(DWORD, ng) Shl 8) Or Cast(DWORD, nb)
          End If
        End If
      Next x
    End If
  Next y
End Sub

Sub RemapPopupDCToAmoled(ByVal hdc As HDC, ByVal offX As Integer, ByVal offY As Integer, ByVal w As Integer, ByVal h As Integer)
  If hdc = NULL OrElse w <= 0 OrElse h <= 0 Then Exit Sub
  Dim As HDC hMemDC = CreateCompatibleDC(hdc)
  Dim As BITMAPINFO bmi
  bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
  bmi.bmiHeader.biWidth = w
  bmi.bmiHeader.biHeight = -h
  bmi.bmiHeader.biPlanes = 1
  bmi.bmiHeader.biBitCount = 32
  bmi.bmiHeader.biCompression = BI_RGB
  Dim As Any Ptr pBits = NULL
  Dim As HBITMAP hbm = CreateDIBSection(hdc, @bmi, DIB_RGB_COLORS, @pBits, NULL, 0)
  If hMemDC <> NULL AndAlso hbm <> NULL AndAlso pBits <> NULL Then
    Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hMemDC, hbm))
    BitBlt(hMemDC, 0, 0, w, h, hdc, offX, offY, SRCCOPY)
    GdiFlush()
    RemapPopupBitsToAmoled(Cast(DWORD Ptr, pBits), w, h)
    BitBlt(hdc, offX, offY, w, h, hMemDC, 0, 0, SRCCOPY)
    SelectObject(hMemDC, ohbm)
  End If
  If hbm <> NULL Then DeleteObject(hbm)
  If hMemDC <> NULL Then DeleteDC(hMemDC)
End Sub

Sub RedrawAmoledPopupClient(ByVal hWnd As HWND)
  Dim As RECT rc
  GetClientRect(hWnd, @rc)
  Dim As Integer w = rc.right - rc.left
  Dim As Integer h = rc.bottom - rc.top
  If w <= 0 OrElse h <= 0 Then Exit Sub
  Dim As HDC hDC = GetDC(hWnd)
  If hDC = NULL Then Exit Sub
  Dim As HDC hMemDC = CreateCompatibleDC(hDC)
  Dim As BITMAPINFO bmi
  bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
  bmi.bmiHeader.biWidth = w
  bmi.bmiHeader.biHeight = -h
  bmi.bmiHeader.biPlanes = 1
  bmi.bmiHeader.biBitCount = 32
  bmi.bmiHeader.biCompression = BI_RGB
  Dim As Any Ptr pBits = NULL
  Dim As HBITMAP hbm = CreateDIBSection(hDC, @bmi, DIB_RGB_COLORS, @pBits, NULL, 0)
  If hMemDC <> NULL AndAlso hbm <> NULL AndAlso pBits <> NULL Then
    Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hMemDC, hbm))
    FillRect(hMemDC, @rc, g_hbrDark)
    DefSubclassProc(hWnd, WM_PRINTCLIENT, Cast(WPARAM, hMemDC), PRF_CLIENT Or PRF_ERASEBKGND)
    GdiFlush()
    RemapPopupBitsToAmoled(Cast(DWORD Ptr, pBits), w, h)
    BitBlt(hDC, 0, 0, w, h, hMemDC, 0, 0, SRCCOPY)
    SelectObject(hMemDC, ohbm)
  End If
  If hbm <> NULL Then DeleteObject(hbm)
  If hMemDC <> NULL Then DeleteDC(hMemDC)
  ReleaseDC(hWnd, hDC)
End Sub

Sub DrawMenuScrollStrip(ByVal hdc As HDC, ByVal rcStrip As RECT, ByVal fillBg As Boolean, ByVal fillEmpty As Boolean)
  Dim As Integer w = rcStrip.right - rcStrip.left
  Dim As Integer h = rcStrip.bottom - rcStrip.top
  If w <= 0 OrElse h <= 0 Then Exit Sub
  Dim As HDC hMemDC = CreateCompatibleDC(hdc)
  Dim As BITMAPINFO bmi
  bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
  bmi.bmiHeader.biWidth = w
  bmi.bmiHeader.biHeight = -h
  bmi.bmiHeader.biPlanes = 1
  bmi.bmiHeader.biBitCount = 32
  bmi.bmiHeader.biCompression = BI_RGB
  Dim As Any Ptr pBits = NULL
  Dim As HBITMAP hbm = CreateDIBSection(hdc, @bmi, DIB_RGB_COLORS, @pBits, NULL, 0)
  If hMemDC = NULL OrElse hbm = NULL OrElse pBits = NULL Then
    If hbm <> NULL Then DeleteObject(hbm)
    If hMemDC <> NULL Then DeleteDC(hMemDC)
    If fillEmpty Then FillRect(hdc, @rcStrip, g_hbrDark)
    Exit Sub
  End If
  Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hMemDC, hbm))
  BitBlt(hMemDC, 0, 0, w, h, hdc, rcStrip.left, rcStrip.top, SRCCOPY)
  GdiFlush()

  Dim As DWORD Ptr pxPtr = Cast(DWORD Ptr, pBits)
  Dim As COLORREF face = GetSysColor(COLOR_MENU)
  Dim As DWORD facePx = ((face And 255) Shl 16) Or (face And &hFF00) Or ((face Shr 16) And 255)
  Dim As Integer bl = w, bt = h, br = -1, bb = -1, faceCount = 0
  For y As Integer = 0 To h - 1
    For x As Integer = 0 To w - 1
      If (pxPtr[y * w + x] And &hFFFFFF) = facePx Then
        faceCount += 1
        If x < bl Then bl = x
        If x > br Then br = x
        If y < bt Then bt = y
        If y > bb Then bb = y
      End If
    Next x
  Next y

  If faceCount > 0 AndAlso faceCount * 2 >= (br - bl + 1) * (bb - bt + 1) Then
    Dim As DWORD stripPx
    If fillBg Then
      stripPx = ((g_clrBg And 255) Shl 16) Or (g_clrBg And &hFF00) Or ((g_clrBg Shr 16) And 255)
    ElseIf bl > 0 Then
      stripPx = pxPtr[bt * w + bl - 1] And &hFFFFFF
    ElseIf br < w - 1 Then
      stripPx = pxPtr[bt * w + br + 1] And &hFFFFFF
    Else
      stripPx = ((g_clrBg And 255) Shl 16) Or (g_clrBg And &hFF00) Or ((g_clrBg Shr 16) And 255)
    End If
    Dim As Integer stripR = (stripPx Shr 16) And 255
    Dim As Integer stripG = (stripPx Shr 8) And 255
    Dim As Integer stripB = stripPx And 255
    Dim As Integer faceL = ((face And 255) * 30 + ((face Shr 8) And 255) * 59 + ((face Shr 16) And 255) * 11) \ 100
    If faceL < 1 Then faceL = 1
    For y As Integer = 0 To h - 1
      For x As Integer = 0 To w - 1
        If x >= bl AndAlso x <= br AndAlso y >= bt AndAlso y <= bb Then
          Dim As DWORD c = pxPtr[y * w + x] And &hFFFFFF
          If c = facePx Then
            pxPtr[y * w + x] = stripPx
          Else
            Dim As Integer l = (((c Shr 16) And 255) * 30 + ((c Shr 8) And 255) * 59 + (c And 255) * 11) \ 100
            If l > faceL Then l = faceL
            Dim As Integer k = faceL - l
            Dim As Integer nr = stripR + ((&hE0 - stripR) * k) \ faceL
            Dim As Integer ng = stripG + ((&hE0 - stripG) * k) \ faceL
            Dim As Integer nb = stripB + ((&hE0 - stripB) * k) \ faceL
            pxPtr[y * w + x] = (Cast(DWORD, nr) Shl 16) Or (Cast(DWORD, ng) Shl 8) Or Cast(DWORD, nb)
          End If
        ElseIf fillBg Then
          pxPtr[y * w + x] = stripPx
        End If
      Next x
    Next y
    BitBlt(hdc, rcStrip.left, rcStrip.top, w, h, hMemDC, 0, 0, SRCCOPY)
  ElseIf fillEmpty Then
    FillRect(hdc, @rcStrip, g_hbrDark)
  End If

  SelectObject(hMemDC, ohbm)
  DeleteObject(hbm)
  DeleteDC(hMemDC)
End Sub

Function IsLightMenuFrame(ByVal hdc As HDC) As Boolean
  If g_bAmoledTheme <> FALSE Then Return True
  Dim As COLORREF probe = GetPixel(hdc, 1, 1)
  Return Not ((probe And &hFF) < 100 AndAlso ((probe Shr 8) And &hFF) < 100 AndAlso ((probe Shr 16) And &hFF) < 100)
End Function

Sub DrawMenuScrollArrows(ByVal hWnd As HWND, ByVal hdc As HDC, ByVal fillBg As Boolean, ByVal fillEmpty As Boolean)
  Dim As RECT rcWin, rcCli
  GetWindowRect(hWnd, @rcWin)
  GetClientRect(hWnd, @rcCli)
  MapWindowPoints(hWnd, NULL, Cast(POINT Ptr, @rcCli), 2)
  Dim As Integer h = rcWin.bottom - rcWin.top
  Dim As Integer frame = rcCli.left - rcWin.left
  Dim As Integer topH = rcCli.top - rcWin.top
  Dim As Integer rightX = rcCli.right - rcWin.left
  Dim As Integer botY = rcCli.bottom - rcWin.top
  If topH > frame Then
    Dim As RECT rTop = Type(frame, frame, rightX, topH)
    DrawMenuScrollStrip(hdc, rTop, fillBg, fillEmpty)
  End If
  If botY < h - frame Then
    Dim As RECT rBot = Type(frame, botY, rightX, h - frame)
    DrawMenuScrollStrip(hdc, rBot, fillBg, fillEmpty)
  End If
End Sub

Sub RedrawMenuScrollArrows(ByVal hWnd As HWND)
  Dim As HDC hdc = GetWindowDC(hWnd)
  If hdc = NULL Then Exit Sub
  DrawMenuScrollArrows(hWnd, hdc, IsLightMenuFrame(hdc), False)
  ReleaseDC(hWnd, hdc)
End Sub

Sub PaintDarkPopupMenuNC(ByVal hWnd As HWND, ByVal hdc As HDC)
  Dim As RECT rcWin, rcCli
  GetWindowRect(hWnd, @rcWin)
  GetClientRect(hWnd, @rcCli)
  MapWindowPoints(hWnd, NULL, Cast(POINT Ptr, @rcCli), 2)

  Dim As Integer w = rcWin.right - rcWin.left
  Dim As Integer h = rcWin.bottom - rcWin.top
  If w <= 2 OrElse h <= 2 Then Exit Sub

  Dim As Boolean fillBg = IsLightMenuFrame(hdc)
  DrawMenuScrollArrows(hWnd, hdc, fillBg, fillBg)
  If Not fillBg Then Exit Sub

  Dim As Integer leftW = rcCli.left - rcWin.left
  Dim As Integer topH = rcCli.top - rcWin.top
  Dim As Integer rightX = rcCli.right - rcWin.left
  Dim As Integer botY = rcCli.bottom - rcWin.top

  If leftW > 0 Then
    Dim As RECT rL = Type(0, 0, leftW, h)
    FillRect(hdc, @rL, g_hbrDark)
  End If
  If topH > 0 Then
    Dim As RECT rT = Type(0, 0, w, IIf(topH > leftW, leftW, topH))
    FillRect(hdc, @rT, g_hbrDark)
  End If
  If rightX < w Then
    Dim As RECT rR = Type(rightX, 0, w, h)
    FillRect(hdc, @rR, g_hbrDark)
  End If
  If botY < h Then
    Dim As RECT rB = Type(0, IIf(h - leftW > botY, h - leftW, botY), w, h)
    FillRect(hdc, @rB, g_hbrDark)
  End If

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
End Sub

Function PopupMenuSubclassProc(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM, ByVal uIdSubclass As UINT_PTR, ByVal dwRefData As DWORD_PTR) As LRESULT
  If uMsg = WM_NCDESTROY Then
    RemovePropW(hWnd, WStr("DarkPopupMenuHooked"))
    RemoveWindowSubclass(hWnd, @PopupMenuSubclassProc, uIdSubclass)
    Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
  End If

  If bDarkModeActive Then
    Select Case uMsg
      Case WM_ERASEBKGND
        Dim As RECT rc
        GetClientRect(hWnd, @rc)
        FillRect(Cast(HDC, wParam), @rc, g_hbrDark)
        Return 1

      Case WM_PAINT
        If g_bAmoledTheme <> FALSE Then
          Dim As PAINTSTRUCT ps
          Dim As HDC hDC = BeginPaint(hWnd, @ps)
          Dim As RECT rc
          GetClientRect(hWnd, @rc)
          Dim As Integer w = rc.right - rc.left
          Dim As Integer h = rc.bottom - rc.top
          If hDC <> NULL AndAlso w > 0 AndAlso h > 0 Then
            Dim As HDC hMemDC = CreateCompatibleDC(hDC)
            Dim As BITMAPINFO bmi
            bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
            bmi.bmiHeader.biWidth = w
            bmi.bmiHeader.biHeight = -h
            bmi.bmiHeader.biPlanes = 1
            bmi.bmiHeader.biBitCount = 32
            bmi.bmiHeader.biCompression = BI_RGB
            Dim As Any Ptr pBits = NULL
            Dim As HBITMAP hbm = CreateDIBSection(hDC, @bmi, DIB_RGB_COLORS, @pBits, NULL, 0)
            If hMemDC <> NULL AndAlso hbm <> NULL AndAlso pBits <> NULL Then
              Dim As HBITMAP ohbm = Cast(HBITMAP, SelectObject(hMemDC, hbm))
              FillRect(hMemDC, @rc, g_hbrDark)
              DefSubclassProc(hWnd, WM_PRINTCLIENT, Cast(WPARAM, hMemDC), PRF_CLIENT Or PRF_ERASEBKGND)
              GdiFlush()
              RemapPopupBitsToAmoled(Cast(DWORD Ptr, pBits), w, h)
              BitBlt(hDC, 0, 0, w, h, hMemDC, 0, 0, SRCCOPY)
              SelectObject(hMemDC, ohbm)
            End If
            If hbm <> NULL Then DeleteObject(hbm)
            If hMemDC <> NULL Then DeleteDC(hMemDC)
          End If
          EndPaint(hWnd, @ps)
          RedrawMenuScrollArrows(hWnd)
          Return 0
        End If
        Dim As LRESULT lResPaint = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        RedrawMenuScrollArrows(hWnd)
        Return lResPaint

      Case WM_PRINTCLIENT
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        If g_bAmoledTheme <> FALSE AndAlso wParam <> 0 Then
          Dim As RECT rc
          GetClientRect(hWnd, @rc)
          RemapPopupDCToAmoled(Cast(HDC, wParam), 0, 0, rc.right - rc.left, rc.bottom - rc.top)
        End If
        Return lRes

      Case MN_SELECTITEM, WM_TIMER
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        If g_bAmoledTheme <> FALSE Then
          RedrawAmoledPopupClient(hWnd)
        End If
        RedrawMenuScrollArrows(hWnd)
        Return lRes

      Case WM_NCPAINT
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        Dim As HDC hdc = GetWindowDC(hWnd)
        If hdc <> NULL Then
          PaintDarkPopupMenuNC(hWnd, hdc)
          ReleaseDC(hWnd, hdc)
        End If
        Return lRes

      Case WM_PRINT
        Dim As LRESULT lRes = DefSubclassProc(hWnd, uMsg, wParam, lParam)
        If wParam <> 0 Then
          If g_bAmoledTheme <> FALSE AndAlso (lParam And PRF_CLIENT) <> 0 Then
            Dim As RECT rcCli, rcWin
            GetClientRect(hWnd, @rcCli)
            GetWindowRect(hWnd, @rcWin)
            Dim As POINT pt = Type(0, 0)
            ClientToScreen(hWnd, @pt)
            RemapPopupDCToAmoled(Cast(HDC, wParam), pt.x - rcWin.left, pt.y - rcWin.top, rcCli.right - rcCli.left, rcCli.bottom - rcCli.top)
          End If
          If (lParam And PRF_NONCLIENT) <> 0 Then
            PaintDarkPopupMenuNC(hWnd, Cast(HDC, wParam))
          End If
        End If
        Return lRes
    End Select
  End If

  Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
End Function

Function MainWndSubclassProc(ByVal hWnd As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM, ByVal uIdSubclass As UINT_PTR, ByVal dwRefData As DWORD_PTR) As LRESULT
  If uMsg = WM_NCDESTROY Then
    RemovePropW(hWnd, WStr("DarkMainSubclass"))
    RemoveWindowSubclass(hWnd, @MainWndSubclassProc, uIdSubclass)
    Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
  End If

  If bDarkModeActive Then
    If uMsg = WM_DRAWITEM Then
      Dim As DRAWITEMSTRUCT Ptr pdis = Cast(DRAWITEMSTRUCT Ptr, lParam)
      If pdis <> NULL AndAlso pdis->CtlType = ODT_MENU Then
        Return HandleDarkOwnerDrawMenuItem(hWnd, uMsg, wParam, lParam, NULL, True)
      End If
    ElseIf uMsg = WM_INITMENU Then
      UpdateDarkModeMenuChecks()
    ElseIf uMsg = WM_COMMAND Then
      Dim As WORD cmdId = LOWORD(wParam)
      If cmdId = IDM_DARKMODE_DEFAULT Then
        SwitchDarkModeVariant(hWnd, FALSE)
        Return 0
      ElseIf cmdId = IDM_DARKMODE_AMOLED Then
        SwitchDarkModeVariant(hWnd, TRUE)
        Return 0
      End If
    End If
  End If

  Return DefSubclassProc(hWnd, uMsg, wParam, lParam)
End Function

Function EnumHookPopupMenuProc stdcall(ByVal hWnd As HWND, ByVal lParam As LPARAM) As WINBOOL
  Dim As WChar className(63)
  GetClassNameW(hWnd, @className(0), 64)
  If lstrcmpiW(@className(0), WStr("#32768")) = 0 Then
    If GetPropW(hWnd, WStr("DarkPopupMenuHooked")) = NULL Then
      If _AllowDarkModeForWindow Then _AllowDarkModeForWindow(hWnd, TRUE)
      SetWindowSubclass(hWnd, @PopupMenuSubclassProc, 118, 0)
      SetPropW(hWnd, WStr("DarkPopupMenuHooked"), Cast(HANDLE, 1))
    End If
  End If
  Return TRUE
End Function

Function EnumUnhookPopupMenuProc stdcall(ByVal hWnd As HWND, ByVal lParam As LPARAM) As WINBOOL
  If GetPropW(hWnd, WStr("DarkPopupMenuHooked")) <> NULL Then
    RemoveWindowSubclass(hWnd, @PopupMenuSubclassProc, 118)
    RemovePropW(hWnd, WStr("DarkPopupMenuHooked"))
  End If
  Return TRUE
End Function

Sub HookPopupMenus()
  EnumThreadWindows(GetCurrentThreadId(), Cast(WNDENUMPROC, @EnumHookPopupMenuProc), 0)
End Sub

Sub UnhookPopupMenus()
  EnumThreadWindows(GetCurrentThreadId(), Cast(WNDENUMPROC, @EnumUnhookPopupMenuProc), 0)
End Sub

Sub HookMainWindow(ByVal hWnd As HWND)
  If hWnd <> NULL AndAlso GetPropW(hWnd, WStr("DarkMainSubclass")) = NULL Then
    SetWindowSubclass(hWnd, @MainWndSubclassProc, 119, 0)
    SetPropW(hWnd, WStr("DarkMainSubclass"), Cast(HANDLE, 1))
  End If
End Sub

Sub UnhookMainWindow(ByVal hWnd As HWND)
  If hWnd <> NULL AndAlso IsWindow(hWnd) AndAlso GetPropW(hWnd, WStr("DarkMainSubclass")) <> NULL Then
    RemoveWindowSubclass(hWnd, @MainWndSubclassProc, 119)
    RemovePropW(hWnd, WStr("DarkMainSubclass"))
  End If
End Sub