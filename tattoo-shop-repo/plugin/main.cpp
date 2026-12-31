// Camera for the tattoo shop: the character stays still, the free camera moves around them.
#include <RE/Skyrim.h>
#include <SKSE/SKSE.h>
#include <algorithm>
#include <cmath>
#include <string>
#include <vector>

namespace
{
	constexpr float kPi = 3.14159265f;
	constexpr auto  kSpeedSetting = "fFreeCameraTranslationSpeed:Camera";
	float           savedSpeed = -1.0f;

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

	// at: point (3) and facing (3) in the bone's own space, then distance. Empty bone = unknown spot.
	// adjust: the player's tweaks: orbit, zoom, move right, move up, pan, tilt.
	void Show(RE::StaticFunctionTag*, std::string boneName, std::vector<float> at, std::vector<float> adjust)
	{
		SKSE::GetTaskInterface()->AddTask([=]() {
			auto camera = RE::PlayerCamera::GetSingleton();
			auto player = RE::PlayerCharacter::GetSingleton();
			auto root = player->Get3D(false);
			if (!root || !camera->IsInFreeCameraMode() || at.size() < 7 || adjust.size() < 6) {
				return;
			}
			auto bone = boneName.empty() ? nullptr : root->GetObjectByName(boneName.c_str());

			RE::NiPoint3 target;
			RE::NiPoint3 facing;
			float        dist;
			if (bone) {
				const RE::NiPoint3 local{ at[0], at[1], at[2] };
				const RE::NiPoint3 normal{ at[3], at[4], at[5] };
				// follows the pose, the character's height and scale
				target = bone->world.translate + bone->world.rotate * (local * bone->world.scale);
				facing = bone->world.rotate * normal;
				dist = at[6] * bone->world.scale;
			} else {
				auto spine = root->GetObjectByName("NPC Spine1 [Spn1]");
				if (!spine) {
					return;
				}
				target = spine->world.translate;
				facing = { std::sin(player->data.angle.z), std::cos(player->data.angle.z), 0.0f };
				dist = 150.0f;
			}

			const float angle = std::atan2(facing.x, facing.y) + adjust[0] * kPi / 180.0f;
			const float raise = std::asin(std::clamp(facing.z, -0.4f, 0.4f));
			const float yaw = angle + kPi;
			dist *= std::clamp(1.0f + adjust[1], 0.3f, 3.0f);

			RE::NiPoint3 position = target;
			position.x += std::sin(angle) * std::cos(raise) * dist + std::cos(yaw) * adjust[2];
			position.y += std::cos(angle) * std::cos(raise) * dist - std::sin(yaw) * adjust[2];
			position.z += std::sin(raise) * dist + adjust[3];

			auto state = static_cast<RE::FreeCameraState*>(camera->currentState.get());
			state->translation = position;
			state->rotationInput.x = raise - adjust[5] * kPi / 180.0f;  // positive pitch looks down
			state->rotationInput.y = yaw + adjust[4] * kPi / 180.0f;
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
