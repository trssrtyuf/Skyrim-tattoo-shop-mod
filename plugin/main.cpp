// Camera for the tattoo shop: the character stays still, the free camera moves around them.
#include <RE/Skyrim.h>
#include <SKSE/SKSE.h>
#include <algorithm>
#include <cmath>
#include <string>

namespace
{
	constexpr float kPi = 3.14159265f;
	constexpr auto  kSpeedSetting = "fFreeCameraTranslationSpeed:Camera";
	float           savedSpeed = -1.0f;

	// What each view looks at: the point "blend" of the way from bone a to bone b.
	// "_left" is the left half of the body texture, which is the character's right side.
	struct View { const char* name; const char* a; const char* b; float blend; };
	constexpr View kViews[] = {
		{ "full", "NPC Pelvis [Pelv]", "NPC Spine1 [Spn1]", 0.0f },
		{ "back", "NPC Spine1 [Spn1]", "NPC Spine2 [Spn2]", 0.5f },
		{ "ass", "NPC Pelvis [Pelv]", "NPC Pelvis [Pelv]", 0.0f },
		{ "neck", "NPC Spine2 [Spn2]", "NPC Head [Head]", 0.5f },
		{ "tits", "NPC Spine2 [Spn2]", "NPC Spine2 [Spn2]", 0.0f },
		{ "belly", "NPC Spine [Spn0]", "NPC Spine1 [Spn1]", 0.5f },
		{ "womb", "NPC Pelvis [Pelv]", "NPC Spine [Spn0]", 0.3f },
		{ "arms_left", "NPC R Forearm [RLar]", "NPC R Forearm [RLar]", 0.0f },
		{ "arms_right", "NPC L Forearm [LLar]", "NPC L Forearm [LLar]", 0.0f },
		{ "thighs_left", "NPC R Thigh [RThg]", "NPC R Calf [RClf]", 0.5f },
		{ "thighs_right", "NPC L Thigh [LThg]", "NPC L Calf [LClf]", 0.5f },
		{ "calves_left", "NPC R Calf [RClf]", "NPC R Foot [Rft ]", 0.5f },
		{ "calves_right", "NPC L Calf [LClf]", "NPC L Foot [Lft ]", 0.5f },
	};

	RE::Setting* SpeedSetting()
	{
		return RE::INISettingCollection::GetSingleton()->GetSetting(kSpeedSetting);
	}

	bool Begin(RE::StaticFunctionTag*)
	{
		SKSE::GetTaskInterface()->AddTask([]() {
			auto camera = RE::PlayerCamera::GetSingleton();
			if (auto speed = SpeedSetting()) {
				savedSpeed = speed->data.f;
				speed->data.f = 0.0f;  // movement keys must not fly the camera
			}
			if (!camera->IsInFreeCameraMode()) {
				camera->ToggleFreeCameraMode(false);
			}
		});
		return true;
	}

	void Show(RE::StaticFunctionTag*, std::string viewName, float orbit, float dist,
		float shiftX, float shiftY, float pan, float tilt)
	{
		SKSE::GetTaskInterface()->AddTask([=]() {
			auto camera = RE::PlayerCamera::GetSingleton();
			auto player = RE::PlayerCharacter::GetSingleton();
			auto root = player->Get3D(false);
			if (!root || !camera->IsInFreeCameraMode()) {
				return;
			}
			const View* view = &kViews[0];
			for (const auto& v : kViews) {
				if (viewName == v.name) {
					view = &v;
				}
			}
			auto a = root->GetObjectByName(view->a);
			auto b = root->GetObjectByName(view->b);
			if (!a || !b) {
				return;
			}
			RE::NiPoint3 target = a->world.translate + (b->world.translate - a->world.translate) * view->blend;

			// Scale distances with the character, judged by head height
			float scale = 1.0f;
			if (auto head = root->GetObjectByName("NPC Head [Head]")) {
				scale = std::clamp((head->world.translate.z - root->world.translate.z) / 115.0f, 0.6f, 1.6f);
			}

			// orbit 0 = in front of the character, 90 = their right side, 180 = behind
			const float angle = player->data.angle.z + orbit * kPi / 180.0f;
			const float yaw = angle + kPi;
			RE::NiPoint3 position = target;
			position.x += std::sin(angle) * dist * scale + std::cos(yaw) * shiftX * scale;
			position.y += std::cos(angle) * dist * scale - std::sin(yaw) * shiftX * scale;
			position.z += shiftY * scale;

			auto state = static_cast<RE::FreeCameraState*>(camera->currentState.get());
			state->translation = position;
			state->rotationInput.x = -tilt * kPi / 180.0f;  // positive pitch looks down
			state->rotationInput.y = yaw + pan * kPi / 180.0f;
		});
	}

	void End(RE::StaticFunctionTag*)
	{
		SKSE::GetTaskInterface()->AddTask([]() {
			auto camera = RE::PlayerCamera::GetSingleton();
			if (camera->IsInFreeCameraMode()) {
				camera->ToggleFreeCameraMode(false);
			}
			auto speed = SpeedSetting();
			if (speed && savedSpeed >= 0.0f) {
				speed->data.f = savedSpeed;
				savedSpeed = -1.0f;
			}
		});
	}

	bool Bind(RE::BSScript::IVirtualMachine* vm)
	{
		vm->RegisterFunction("Begin", "TattooShopCam", Begin);
		vm->RegisterFunction("Show", "TattooShopCam", Show);
		vm->RegisterFunction("End", "TattooShopCam", End);
		return true;
	}
}

SKSEPluginLoad(const SKSE::LoadInterface* skse)
{
	SKSE::Init(skse);
	return SKSE::GetPapyrusInterface()->Register(Bind);
}
