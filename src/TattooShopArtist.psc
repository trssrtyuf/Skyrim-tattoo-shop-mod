Scriptname TattooShopArtist extends Actor
; Livia: walk up, activate, pick from her menu

Message Property Menu Auto

bool busy = false

Event OnInit()
    BlockActivation(true)
EndEvent

Event OnLoad()
    BlockActivation(true)
EndEvent

Event OnActivate(ObjectReference akActionRef)
    if akActionRef != Game.GetPlayer() || busy
        return
    endif
    busy = true
    if Menu.Show() == 0
        Debug.Notification("Livia: Take your time. It's only forever.")
        ; Out of the camera's way while you browse
        SetAlpha(0.0, true)
        bool bought = TattooShopTest.Open("Body")
        SetAlpha(1.0, true)
        if bought
            Debug.Notification("Livia: Hold still. Or don't, and we'll call it abstract.")
        else
            Debug.Notification("Livia: Fine. Your skin can stay boring another day.")
        endif
    endif
    busy = false
EndEvent
