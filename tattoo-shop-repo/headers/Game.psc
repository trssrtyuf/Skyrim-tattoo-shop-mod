Scriptname Game Hidden
Actor Function GetPlayer() global native
Function ForceThirdPerson() global native
Function DisablePlayerControls(bool abMovement = true, bool abFighting = true, bool abCamSwitch = false, bool abLooking = false, bool abSneaking = false, bool abMenu = true, bool abActivate = true, bool abJournalTabs = false, int aiDisablePOVType = 0) global native
Function EnablePlayerControls(bool abMovement = true, bool abFighting = true, bool abCamSwitch = true, bool abLooking = true, bool abSneaking = true, bool abMenu = true, bool abActivate = true, bool abJournalTabs = true, int aiDisablePOVType = 0) global native
Form Function GetFormFromFile(int aiFormID, string asFilename) global native
Function ForceFirstPerson() global native
Function UpdateThirdPerson() global native
Function SetPlayerAIDriven(bool abAIDriven = true) global native
