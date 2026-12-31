Scriptname TattooShopTest Hidden
; F10 opens the shop. Left/Right = designs, Up/Down = view, Enter = buy, Backspace = leave
; Tune a view: WASD = move camera, IJKL = tilt, Z/C = circle, Q/E = zoom, R = save

Function Open(string area) global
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
        return
    endif

    ; Undress the part being tattooed
    int mask = 0x00000004
    if area == "Hands"
        mask = 0x00000008
    elseif area == "Feet"
        mask = 0x00000080
    elseif area == "Face"
        mask = 0x00000001
    endif
    Armor worn = player.GetWornForm(mask) as Armor
    if worn
        player.UnequipItem(worn, false, true)
    endif

    Game.ForceThirdPerson()
    Utility.Wait(0.5)
    ; movement, fighting, camSwitch, looking, sneaking, menu, activate, journal
    Game.DisablePlayerControls(true, true, true, true, true, true, true, false)

    ; Camera views and tattoo locations are read fresh each time, so edits need no recompile
    string folder = "Data/SKSE/Plugins/TattooShop/"
    int views = JValue.retain(JValue.readFromFile(folder + "cameras.json"))
    int places = JValue.retain(JValue.readFromFile(folder + "locations.json"))
    string[] names = ViewNames()
    int view = 0
    if !TattooShopCam.Begin()
        Debug.MessageBox("TattooShopCam.dll is not loaded, so the camera will not move.")
    endif
    Utility.Wait(0.2)

    int index = 0
    int slot = -1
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
            else
                Debug.Notification(label + " can't be applied (no free slot?)")
            endif
            view = names.Find(JMap.getStr(places, JMap.getStr(pick, "texture"), "full"))
            if view < 0
                view = 0
            endif
            ShowView(views, names[view])
            JValue.release(pick)
            SlaveTats.synchronize_tattoos(player, true)
            if added
                ; Shown last, so the message follows the preview it describes
                Debug.Notification(label + " [" + names[view] + "] - " + price + " gold")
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
        elseif pressed == 200      ; Up
            view = (view + 1) % names.Length
            ShowView(views, names[view])
        elseif pressed == 208      ; Down
            view = (view + names.Length - 1) % names.Length
            ShowView(views, names[view])
        elseif pressed == 17       ; W
            Nudge(views, names[view], "y", 4.0)
        elseif pressed == 31       ; S
            Nudge(views, names[view], "y", -4.0)
        elseif pressed == 30       ; A
            Nudge(views, names[view], "x", -4.0)
        elseif pressed == 32       ; D
            Nudge(views, names[view], "x", 4.0)
        elseif pressed == 23       ; I
            Nudge(views, names[view], "tilt", 3.0)
        elseif pressed == 37       ; K
            Nudge(views, names[view], "tilt", -3.0)
        elseif pressed == 36       ; J
            Nudge(views, names[view], "pan", -3.0)
        elseif pressed == 38       ; L
            Nudge(views, names[view], "pan", 3.0)
        elseif pressed == 44       ; Z
            Nudge(views, names[view], "orbit", -10.0)
        elseif pressed == 46       ; C
            Nudge(views, names[view], "orbit", 10.0)
        elseif pressed == 16       ; Q
            Nudge(views, names[view], "dist", -6.0)
        elseif pressed == 18       ; E
            Nudge(views, names[view], "dist", 6.0)
        elseif pressed == 19       ; R
            JValue.writeToFile(views, folder + "cameras.json")
            Debug.Notification("Camera views saved")
        elseif pressed == 14       ; Backspace
            browsing = false
        elseif pressed == 28 && slot >= 0   ; Enter
            Form coin = Game.GetFormFromFile(0xF, "Skyrim.esm")
            if player.GetItemCount(coin) >= price
                player.RemoveItem(coin, price)
                bought = true
                browsing = false
            else
                Debug.Notification("You can't afford that.")
            endif
        endif
    endwhile

    if !bought && slot >= 0
        SlaveTats.remove_tattoo_from_slot(player, area, slot, true, true)
        SlaveTats.synchronize_tattoos(player, true)
    endif

    TattooShopCam.End()
    JValue.release(views)
    JValue.release(places)

    if worn
        player.EquipItem(worn, false, true)
    endif
    Game.EnablePlayerControls()
    JValue.release(query)
    JValue.release(found)

    if bought
        Debug.Notification("Enjoy your new ink.")
    endif
EndFunction

string[] Function ViewNames() global
    string[] n = new string[13]
    n[0] = "full"
    n[1] = "back"
    n[2] = "ass"
    n[3] = "neck"
    n[4] = "tits"
    n[5] = "belly"
    n[6] = "womb"
    n[7] = "arms_left"
    n[8] = "arms_right"
    n[9] = "thighs_left"
    n[10] = "thighs_right"
    n[11] = "calves_left"
    n[12] = "calves_right"
    return n
EndFunction

Function ShowView(int views, string viewName) global
    int v = JMap.getObj(views, viewName)
    if v
        TattooShopCam.Show(viewName, JMap.getFlt(v, "orbit"), JMap.getFlt(v, "dist"), JMap.getFlt(v, "x"), JMap.getFlt(v, "y"), JMap.getFlt(v, "pan"), JMap.getFlt(v, "tilt"))
    endif
EndFunction

Function Nudge(int views, string viewName, string setting, float amount) global
    int v = JMap.getObj(views, viewName)
    if v
        JMap.setFlt(v, setting, JMap.getFlt(v, setting) + amount)
        ShowView(views, viewName)
    endif
EndFunction

; Waits for keys to be released, then for one of ours to be pressed
int Function NextKey() global
    int[] codes = new int[19]
    codes[0] = 203
    codes[1] = 205
    codes[2] = 28
    codes[3] = 14
    codes[4] = 200
    codes[5] = 208
    codes[6] = 19
    codes[7] = 17
    codes[8] = 31
    codes[9] = 30
    codes[10] = 32
    codes[11] = 23
    codes[12] = 37
    codes[13] = 36
    codes[14] = 38
    codes[15] = 44
    codes[16] = 46
    codes[17] = 16
    codes[18] = 18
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
