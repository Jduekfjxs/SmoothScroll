#Requires AutoHotkey v2.0
#SingleInstance Force
;
; 像素级平滑滚动脚本（AHK v2）
; - 拦截滚轮事件，按小步增量投递 WM_MOUSEWHEEL/WM_MOUSEHWHEEL
; - 支持垂直与水平滚动，并提供速度、加速度、每次滚动行数的可调参数

CoordMode("Mouse", "Screen")

WHEEL_DELTA := 120 ; Windows 约定的每一刻度的基础 delta 值

; 可调参数
scrollSpeed := 16        ; 滚动速度：每帧基础增量（越大越快）
scrollAccel := 8        ; 滚动加速度：每帧在当前速度上增加的量
maxStep := 120          ; 最大单帧增量：制加速上限限，避免过快
linesPerNotch := 1.0    ; 每次滚动行数：放大/缩小单次滚轮刻度的效果

; 状态变量
scrollAccum := 0        ; 垂直累计待发送的 delta
hscrollAccum := 0       ; 水平累计待发送的 delta
currStepV := scrollSpeed
currStepH := scrollSpeed
targetHwnd := 0
targetX := 0
targetY := 0

; 热键：滚轮方向
WheelUp:: AddScroll(1)
WheelDown:: AddScroll(-1)
WheelLeft:: AddHScroll(-1)
WheelRight:: AddHScroll(1)

AddScroll(dir) {
    global WHEEL_DELTA, linesPerNotch, scrollAccum, currStepV, targetHwnd, targetX, targetY, scrollSpeed
    MouseGetPos(&mx, &my, &hwnd)
    prevSign := (scrollAccum > 0) ? 1 : ((scrollAccum < 0) ? -1 : 0)
    ; 记录目标窗口与坐标
    targetHwnd := hwnd
    targetX := mx
    targetY := my
    ; 按设定的每次滚动行数扩大单次刻度的 delta
    notchDelta := Round(WHEEL_DELTA * linesPerNotch)
    scrollAccum += dir * notchDelta
    newSign := (scrollAccum > 0) ? 1 : ((scrollAccum < 0) ? -1 : 0)
    ; 方向变化则重置速度到基础值，避免反向残留加速
    if (prevSign != 0 && newSign != prevSign)
        currStepV := scrollSpeed
    SetTimer(SmoothV, 10)
}

AddHScroll(dir) {
    global WHEEL_DELTA, linesPerNotch, hscrollAccum, currStepH, targetHwnd, targetX, targetY, scrollSpeed
    MouseGetPos(&mx, &my, &hwnd)
    prevSign := (hscrollAccum > 0) ? 1 : ((hscrollAccum < 0) ? -1 : 0)
    targetHwnd := hwnd
    targetX := mx
    targetY := my
    notchDelta := Round(WHEEL_DELTA * linesPerNotch)
    hscrollAccum += dir * notchDelta
    newSign := (hscrollAccum > 0) ? 1 : ((hscrollAccum < 0) ? -1 : 0)
    if (prevSign != 0 && newSign != prevSign)
        currStepH := scrollSpeed
    SetTimer(SmoothH, 10)
}

SmoothV() {
    global scrollAccum, currStepV, scrollSpeed, scrollAccel, maxStep, targetHwnd, targetX, targetY
    if (scrollAccum = 0) {
        currStepV := scrollSpeed
        SetTimer(SmoothV, 0)
        return
    }
    mag := Min(currStepV, Abs(scrollAccum))
    sign := (scrollAccum > 0) ? 1 : -1
    step := sign * mag
    wParam := step << 16
    lParam := (targetX & 0xFFFF) | ((targetY & 0xFFFF) << 16)
    PostMessage(0x20A, wParam, lParam, targetHwnd)
    scrollAccum -= step
    ; 按加速度提升当前速度，限制到最大步进
    currStepV := Min(currStepV + scrollAccel, maxStep)
}

SmoothH() {
    global hscrollAccum, currStepH, scrollSpeed, scrollAccel, maxStep, targetHwnd, targetX, targetY
    if (hscrollAccum = 0) {
        currStepH := scrollSpeed
        SetTimer(SmoothH, 0)
        return
    }
    mag := Min(currStepH, Abs(hscrollAccum))
    sign := (hscrollAccum > 0) ? 1 : -1
    step := sign * mag
    wParam := step << 16
    lParam := (targetX & 0xFFFF) | ((targetY & 0xFFFF) << 16)
    PostMessage(0x20E, wParam, lParam, targetHwnd)
    hscrollAccum -= step
    currStepH := Min(currStepH + scrollAccel, maxStep)
}
