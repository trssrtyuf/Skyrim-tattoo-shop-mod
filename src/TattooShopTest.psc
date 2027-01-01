Scriptname TattooShopTest Hidden
; F10 opens the shop. Left/Right = designs, Enter = buy, Backspace = leave
; Camera tweaks: WASD = move, IJKL = tilt, Z/C = circle, Q/E = zoom, X = reset, R = save

; Returns true if a tattoo was bought
bool Function Open(string area) global
    Actor player = Game.GetPlayer()
    int price = 100

    int query = JValue.retain(JMap.object())
    int found = JValue.retain(JArray.object())
    JMap.setStr(query, "area", area)
    bool failed = SlaveTats.query_available_tattoos(query, found)
    int total = JArray.count(found)

    if !failed && total == 0
        ; The saved list may be older than the installed packs, so rebuild it once
        SlaveTats.compile_cache()
        failed = SlaveTats.query_available_tattoos(query, found)
        total = JArray.count(found)
    endif

    if failed || total == 0
        int files = JValue.readFromDirectory("Data\\Textures\\Actors\\Character\\slavetats\\", ".json")
        Debug.MessageBox("No tattoos found for " + area + ". JContainers API: " + JContainers.APIVersion() + ", pack files seen: " + JMap.count(files))
        JValue.release(query)
        JValue.release(found)
        return false
    endif

    Armor worn = player.GetWornForm(0x00000004) as Armor
    if worn
        player.UnequipItem(worn, false, true)
    endif

    Game.ForceThirdPerson()
    Utility.Wait(0.5)
    ; movement, fighting, camSwitch, looking, sneaking, menu, activate, journal
    Game.DisablePlayerControls(true, true, true, true, true, true, true, false)

    ; Where each tattoo is (made by the tagger) and the player's own camera tweaks
    string folder = "Data/SKSE/Plugins/TattooShop/"
    int places = JValue.retain(JValue.readFromFile(folder + "locations.json"))
    int tweaks = JValue.readFromFile(folder + "tweaks.json")
    if !tweaks
        tweaks = JMap.object()
    endif
    JValue.retain(tweaks)
    if !TattooShopCam.Begin()
        Debug.MessageBox("TattooShopCam.dll is not loaded, so the camera will not move.")
    endif
    Utility.Wait(0.2)

    int index = 0
    int slot = -1
    int entry = 0
    int tweak = 0
    bool browsing = true
    bool bought = false
    bool redraw = true

    while browsing
        if redraw
            ; Take the last preview off before putting the next one on
            if slot >= 0
                SlaveTats.remove_tattoo_from_slot(player, area, slot, true, true)
                slot = -1
            endif

            int pick = JValue.retain(JValue.deepCopy(JArray.getObj(found, index)))
            ; Ignore preset slots, so a preview never replaces a tattoo you own
            JMap.removeKey(pick, "slot")
            int added = SlaveTats.add_and_get_tattoo(player, pick, -1, false, true)
            string label = (index + 1) + "/" + total + ": " + JMap.getStr(pick, "name")
            if added
                slot = JMap.getInt(added, "slot")
            endif

            string texture = JMap.getStr(pick, "texture")
            entry = JMap.getObj(places, texture)
            tweak = JMap.getObj(tweaks, texture)
            if !tweak
                tweak = JMap.object()
                JMap.setObj(tweaks, texture, tweak)
            endif
            Aim(entry, tweak)
            JValue.release(pick)
            SlaveTats.synchronize_tattoos(player, true)

            if !added
                Debug.Notification(label + " can't be applied (no free slot?)")
            elseif !entry
                Debug.Notification(label + " - " + price + " gold (location unknown)")
            else
                Debug.Notification(label + " - " + price + " gold")
            endif
            redraw = false
        endif

        int pressed = NextKey()
        if pressed == 205          ; Right
            index = (index + 1) % total
            redraw = true
        elseif pressed == 203      ; Left
            index = (index + total - 1) % total
            redraw = true
        elseif pressed == 17       ; W
            Nudge(entry, tweak, "y", 3.0)
        elseif pressed == 31       ; S
            Nudge(entry, tweak, "y", -3.0)
        elseif pressed == 30       ; A
            Nudge(entry, tweak, "x", -3.0)
        elseif pressed == 32       ; D
            Nudge(entry, tweak, "x", 3.0)
        elseif pressed == 23       ; I
            Nudge(entry, tweak, "tilt", 3.0)
        elseif pressed == 37       ; K
            Nudge(entry, tweak, "tilt", -3.0)
        elseif pressed == 36       ; J
            Nudge(entry, tweak, "pan", -3.0)
        elseif pressed == 38       ; L
            Nudge(entry, tweak, "pan", 3.0)
        elseif pressed == 44       ; Z
            Nudge(entry, tweak, "orbit", -15.0)
        elseif pressed == 46       ; C
            Nudge(entry, tweak, "orbit", 15.0)
        elseif pressed == 16       ; Q
            Nudge(entry, tweak, "zoom", -0.1)
        elseif pressed == 18       ; E
            Nudge(entry, tweak, "zoom", 0.1)
        elseif pressed == 45       ; X
            JValue.clear(tweak)
            Aim(entry, tweak)
        elseif pressed == 19       ; R
            JValue.writeToFile(tweaks, folder + "tweaks.json")
            Debug.Notification("Camera tweaks saved")
        elseif pressed == 14       ; Backspace
            browsing = false
        elseif pressed == 28 && slot >= 0   ; Enter
            Form coin = Game.GetFormFromFile(0xF, "Skyrim.esm")
            if player.GetItemCount(coin) >= price
                player.RemoveItem(coin, price)
                bought = true
                browsing = false
            else
                Debug.Notification("Livia: I don't work for exposure. Yours or mine.")
            endif
        endif
    endwhile

    if !bought && slot >= 0
        SlaveTats.remove_tattoo_from_slot(player, area, slot, true, true)
        SlaveTats.synchronize_tattoos(player, true)
    endif

    TattooShopCam.End()
    if worn
        player.EquipItem(worn, false, true)
    endif
    Game.EnablePlayerControls()
    JValue.release(query)
    JValue.release(found)
    JValue.release(places)
    JValue.release(tweaks)

    return bought
EndFunction

Function Aim(int entry, int tweak) global
    string bone = ""
    float[] at = new float[7]
    if entry
        bone = JMap.getStr(entry, "bone")
        int values = JMap.getObj(entry, "at")
        int i = 0
        while i < 7
            at[i] = JArray.getFlt(values, i)
            i += 1
        endwhile
    endif
    float[] adjust = new float[6]
    adjust[0] = JMap.getFlt(tweak, "orbit")
    adjust[1] = JMap.getFlt(tweak, "zoom")
    adjust[2] = JMap.getFlt(tweak, "x")
    adjust[3] = JMap.getFlt(tweak, "y")
    adjust[4] = JMap.getFlt(tweak, "pan")
    adjust[5] = JMap.getFlt(tweak, "tilt")
    TattooShopCam.Show(bone, at, adjust)
EndFunction

Function Nudge(int entry, int tweak, string setting, float amount) global
    JMap.setFlt(tweak, setting, JMap.getFlt(tweak, setting) + amount)
    Aim(entry, tweak)
EndFunction

; Waits for keys to be released, then for one of ours to be pressed
int Function NextKey() global
    int[] codes = new int[18]
    codes[0] = 203
    codes[1] = 205
    codes[2] = 28
    codes[3] = 14
    codes[4] = 19
    codes[5] = 17
    codes[6] = 31
    codes[7] = 30
    codes[8] = 32
    codes[9] = 23
    codes[10] = 37
    codes[11] = 36
    codes[12] = 38
    codes[13] = 44
    codes[14] = 46
    codes[15] = 16
    codes[16] = 18
    codes[17] = 45
    bool held = true
    while held
        held = false
        int i = 0
        while i < codes.Length
            held = held || Input.IsKeyPressed(codes[i])
            i += 1
        endwhile
        Utility.Wait(0.05)
    endwhile
    while true
        int j = 0
        while j < codes.Length
            if Input.IsKeyPressed(codes[j])
                return codes[j]
            endif
            j += 1
        endwhile
        Utility.Wait(0.05)
    endwhile
EndFunction
