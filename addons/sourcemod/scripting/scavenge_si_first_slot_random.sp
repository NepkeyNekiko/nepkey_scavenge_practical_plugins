#include <sourcemod>
#define GameDataFile "scavenge_si_first_slot_random"
#define OffsetName	 "m_iInfectedFirstSlot"
#define AddressName	 "CDirector"

Address g_pCDirector;
int		g_iFirstSlotOffset;

ConVar	g_cvPluginMode, g_cvDebug;

public Plugin myinfo =
{
	name		= "[L4D2] Randomized SI First Slot",
	author		= "Nepkey",
	description = "Randomized SI first slot in scavenge.",
	version		= "1.0",
	url			= "https://github.com/NepkeyNekiko/nepkey_scavenge_practical_plugins"
};

public void OnPluginStart()
{
	Handle hConfig = LoadGameConfigFile(GameDataFile);
	if (!hConfig)
	{
		SetFailState("Gamedata '%s.txt' missing or corrupt.", GameDataFile);
	}

	g_iFirstSlotOffset = GameConfGetOffset(hConfig, OffsetName);
	if (g_iFirstSlotOffset == -1) SetFailState("Failed to get offset '%s'.", OffsetName);

	g_pCDirector = GameConfGetAddress(hConfig, AddressName);
	if (g_pCDirector == Address_Null) SetFailState("Failed to get address of '%s'.", AddressName);

	delete hConfig;

	// 0 = 禁用, 1 = 在每回合的上半场更改, 2 = 只在比赛结束时更改
	g_cvPluginMode = CreateConVar("scavenge_si_first_slot_random_mode", "1", "0 = disabled, 1 = the first half of each round, 2 = only at the end of the match");
	g_cvDebug	   = CreateConVar("scavenge_si_first_slot_random_debug", "0");

	HookEvent("scavenge_round_finished", OnScavengeRoundEnd);
	HookEvent("scavenge_match_finished", OnScavengeMatchEnd);

	RegServerCmd("sm_set_si_first_slot", CMD_SetSIFirstSlot, "Set the first slot value immediately, leaving the parameter blank indicates the use of a random value");
}

Action CMD_SetSIFirstSlot(int a)
{
	if (!a)
	{
		SetInfectedFirstSlot();
		PrintDebugInfo();
	}
	else
	{
		int value = GetCmdArgInt(1);
		SetInfectedFirstSlot(value, false);
		SetInfectedFirstSlot();
	}
	return Plugin_Handled;
}

void OnScavengeRoundEnd(Event e, const char[] n, bool b)
{
	if (g_cvPluginMode.IntValue == 1)
	{
		SetInfectedFirstSlot();
		PrintDebugInfo();
	}
}

void OnScavengeMatchEnd(Event e, const char[] n, bool b)
{
	// match_finished时不发生round_finished, 故此处是 > 0
	if (g_cvPluginMode.IntValue > 0)
	{
		SetInfectedFirstSlot();
		PrintDebugInfo();
	}
}

void PrintDebugInfo()
{
	if (g_cvDebug.BoolValue) PrintToServer("Randomly set SI first slot value to: %d", GetInfectedFirstSlot());
}

stock int GetInfectedFirstSlot()
{
	return view_as<int>(LoadFromAddress(g_pCDirector + view_as<Address>(g_iFirstSlotOffset), NumberType_Int32));
}

stock void SetInfectedFirstSlot(int value = 1, bool random = true)
{
	int newValue = random ? GetRandomInt(1, 6) : value;
	// 非负数处理，不过正常来说上层调用不应该传入负数
	newValue	 = (newValue % 6 + 6) % 6 + 1;
	StoreToAddress(g_pCDirector + view_as<Address>(g_iFirstSlotOffset), newValue, NumberType_Int32);
}