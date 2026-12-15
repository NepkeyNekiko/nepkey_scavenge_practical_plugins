#include <sourcemod>
#include <dhooks>
#include <sdktools>
#include <colors>

#define GameDataFile			  "scavenge_early_end"
#define EndScavengeRoundSignature "CDirectorScavengeMode::EndScavengeRound"
#define ScavengeModePtrOffset	  "ScavengeModePtr"
#define CDirectorAddress		  "CDirector"
#define UpdateScenarioFunction	  "Dhooks::CDirectorScavengeMode::ScavengeUpdateScenarioState"
#define HasSurLeftSafeAreaOffset  "bHasAnySurvivorLeftSafeArea"

Address g_pCDirectorScavengeMode;
Address g_pCDirector;
int		g_iHasSurLeftSafeAreaOffset;
Handle	g_hEndScavengeRound;

ConVar	g_cvPluginEnable;
ConVar	g_cvPrintEndType;
bool	g_bPluginEnable;

public Plugin myinfo =
{
	name		= "[L4D2] Scavenge Early End",
	author		= "Nepkey",
	description = "Ends the scavenge round early once the outcome is already decided.",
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

	StartPrepSDKCall(SDKCall_Raw);
	if (!PrepSDKCall_SetFromConf(hConfig, SDKConf_Signature, EndScavengeRoundSignature))
		SetFailState("Failed to prepare SDK call '%s'.", EndScavengeRoundSignature);

	g_hEndScavengeRound = EndPrepSDKCall();
	if (!g_hEndScavengeRound)
		SetFailState("Failed to end prepare SDK call '%s'.", EndScavengeRoundSignature);

	int ptr = GameConfGetOffset(hConfig, ScavengeModePtrOffset);
	if (ptr == -1) SetFailState("Failed to get offset '%s'.", ScavengeModePtrOffset);
	g_pCDirector = GameConfGetAddress(hConfig, CDirectorAddress);
	if (g_pCDirector == Address_Null) SetFailState("Failed to get address of '%s'.", CDirectorAddress);
	g_pCDirectorScavengeMode	= LoadFromAddress(g_pCDirector + view_as<Address>(ptr), NumberType_Int32);

	g_iHasSurLeftSafeAreaOffset = GameConfGetOffset(hConfig, HasSurLeftSafeAreaOffset);
	if (g_iHasSurLeftSafeAreaOffset == -1) SetFailState("Failed to get offset '%s'.", HasSurLeftSafeAreaOffset);

	CreateDhookEx(hConfig, UpdateScenarioFunction, true, OnScavengeUpdateScenarioState);
	delete hConfig;

	LoadTranslations("scavenge_early_end.phrases");

	HookEvent("gascan_pour_completed", OnGasCanPourCompleted);

	g_cvPluginEnable = CreateConVar("scavenge_early_end_enable", "1");
	g_cvPluginEnable.AddChangeHook(OnConVarChanged);
	g_cvPrintEndType = CreateConVar("scavenge_early_end_print", "1");
	OnConVarChanged(null, "", "");
}

MRESReturn OnScavengeUpdateScenarioState(Handle hParams)
{
	if (!g_bPluginEnable || IsFirstHalfRound() || !IsGameStarted()) return MRES_Ignored;
	CheckEarlyEndRound();
	return MRES_Ignored;
}

void OnGasCanPourCompleted(Event e, const char[] n, bool b)
{
	OnScavengeUpdateScenarioState(null);
}

void OnConVarChanged(ConVar c, const char[] o, const char[] n)
{
	g_bPluginEnable = g_cvPluginEnable.BoolValue;
}

void CheckEarlyEndRound()
{
	int	  RoundNum		  = GameRules_GetProp("m_nRoundNumber");
	bool  bTeamFlip		  = !!GameRules_GetProp("m_bAreTeamsFlipped");
	// 调用处已将上半场筛除，即使不修正，错误结果也不会参与到计算中
	// if (IsFirstHalfRound()) bTeamFlip = !bTeamFlip;
	int	  firstHalfScore  = GameRules_GetProp("m_iScavengeTeamScore", _, (2 * (RoundNum - 1)) + (bTeamFlip ? 0 : 1));
	int	  secondHalfScore = GameRules_GetProp("m_iScavengeTeamScore", _, (2 * (RoundNum - 1)) + (bTeamFlip ? 1 : 0));
	float firstHalfTime	  = GameRules_GetPropFloat("m_flRoundDuration", (bTeamFlip ? 0 : 1));
	float roundDuration	  = GetGameTime() - GameRules_GetPropFloat("m_flRoundStartTime");

	// 1:上半场分数达到目标，下半场经过时间已大于上半场用时
	// 2:上半场分数未达到目标，下半场达相同分数的用时小于上半场
	// 3:上半场没灌油，下半场存活时间比上半场长
	if (firstHalfScore == GameRules_GetProp("m_nScavengeItemsGoal"))
	{
		if (roundDuration > firstHalfTime) CallRoundEnd(1);
	}
	else if (firstHalfScore > 0 && firstHalfScore == secondHalfScore)
	{
		if (roundDuration < firstHalfTime) CallRoundEnd(2);
	}
	else if (firstHalfScore == 0)
	{
		if (roundDuration >= firstHalfTime) CallRoundEnd(3);
	}
}

void CallRoundEnd(int type)
{
	if (GameRules_GetPropFloat("m_flRoundEndTime") == 0.0)
	{
		SDKCall(g_hEndScavengeRound, g_pCDirectorScavengeMode);
		if (g_cvPrintEndType.BoolValue)
		{
			char sTrans[32];
			FormatEx(sTrans, sizeof(sTrans), "EarlyType%d", type);
			CPrintToChatAll("%t%t", "Tag", sTrans);
		}
	}
}

bool IsGameStarted()
{
	return !!LoadFromAddress(g_pCDirector + view_as<Address>(g_iHasSurLeftSafeAreaOffset), NumberType_Int8);
}

stock void CreateDhookEx(Handle hGamedata, const char[] dhookName, bool post, DHookCallback callback)
{
	Handle hDetour = DHookCreateFromConf(hGamedata, dhookName);
	if (!hDetour) SetFailState("Failed to find '%s' signature.", dhookName);
	if (!DHookEnableDetour(hDetour, post, callback))
		SetFailState("Failed to detour '%s'.", dhookName);
	delete hDetour;
}

stock bool IsFirstHalfRound()
{
	return !GameRules_GetProp("m_bInSecondHalfOfRound");
}