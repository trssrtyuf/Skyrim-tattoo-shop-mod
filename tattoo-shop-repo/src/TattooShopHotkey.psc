Scriptname TattooShopHotkey extends Quest
; F10 opens the body tattoo test

bool busy = false

Event OnInit()
    RegisterForKey(68)    ; F10
    Debug.Notification("Tattoo test ready: press F10")
EndEvent

Event OnKeyDown(int keyCode)
    if keyCode == 68 && !busy && !Utility.IsInMenuMode() && !UI.IsTextInputEnabled()
        busy = true
        TattooShopTest.Open("Body")
        busy = false
    endif
EndEvent
