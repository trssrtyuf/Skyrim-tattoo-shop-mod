Scriptname TattooShopSetup extends Quest
; F11 brings Livia to where you stand. F10 still opens the shop directly, for testing.

ActorBase Property ArtistBase Auto

Actor artist
bool busy = false

Event OnInit()
    RegisterForKey(68)    ; F10
    RegisterForKey(87)    ; F11
    Debug.Notification("Tattoo shop ready: F11 places Livia")
EndEvent

Event OnKeyDown(int keyCode)
    if busy || Utility.IsInMenuMode() || UI.IsTextInputEnabled()
        return
    endif
    busy = true
    if keyCode == 87
        PlaceArtist()
    elseif keyCode == 68
        TattooShopTest.Open("Body")
    endif
    busy = false
EndEvent

Function PlaceArtist()
    Actor player = Game.GetPlayer()
    float facing = player.GetAngleZ()
    if !artist
        artist = player.PlaceAtMe(ArtistBase, 1, true) as Actor
    endif
    artist.MoveTo(player, 90.0 * Math.Sin(facing), 90.0 * Math.Cos(facing), 0.0)
    artist.SetAngle(0.0, 0.0, facing + 180.0)
    artist.BlockActivation(false)    ; older versions blocked talking
EndFunction
