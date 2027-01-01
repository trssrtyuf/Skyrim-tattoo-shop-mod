Scriptname TattooShopArtist extends Actor
; Livia: talk to her; the dialogue calls StartShop

Message Property Menu Auto    ; no longer shown, kept so older records still match

bool busy = false

Event OnLoad()
    BlockActivation(false)
EndEvent

Function StartShop()
    if busy
        return
    endif
    busy = true
    while UI.IsMenuOpen("Dialogue Menu")
        Utility.Wait(0.1)
    endwhile
    ; Out of the camera's way while you browse
    SetAlpha(0.0, true)
    bool bought = TattooShopTest.Open("Body")
    SetAlpha(1.0, true)
    if bought
        Debug.Notification("Livia: Hold still. Or don't, and we'll call it abstract.")
    else
        Debug.Notification("Livia: Fine. Your skin can stay boring another day.")
    endif
    busy = false
EndFunction
