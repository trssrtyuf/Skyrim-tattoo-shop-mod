Scriptname ObjectReference extends Form Hidden
int Function GetItemCount(Form akItem) native
Function RemoveItem(Form akItemToRemove, int aiCount = 1, bool abSilent = false, ObjectReference akOtherContainer = None) native
float Function GetAngleZ() native
Function SetAngle(float afXAngle, float afYAngle, float afZAngle) native
ObjectReference Function PlaceAtMe(Form akFormToPlace, int aiCount = 1, bool abForcePersist = false, bool abInitiallyDisabled = false) native
Function MoveTo(ObjectReference akTarget, float afXOffset = 0.0, float afYOffset = 0.0, float afZOffset = 0.0, bool abMatchRotation = true) native
Function BlockActivation(bool abBlocked = true) native
Event OnLoad()
EndEvent
Event OnActivate(ObjectReference akActionRef)
EndEvent
