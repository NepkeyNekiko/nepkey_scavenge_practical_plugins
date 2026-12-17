#include <sourcemod>
#include <dhooks>
#include <l4d2util>
#include <colors>
#include <left4dhooks>
#include <builtinvotes>
#undef REQUIRE_PLUGIN
#include <l4d2lib>
#include <readyup>

#define GameDataFile			   "scavenge_tank_available"
#define DataFile				   "data/scavenge_tanks.txt"
#define IncrementTeamScoreFunction "DHook::CDirectorScavengeMode::IncrementScavengeTeamScore"
#define UnfreezeTeamFunction	   "DHook::CDirectorSessionManager::UnfreezeTeam"
#define CDirectorAddress		   "CDirector"

methodmap CDirector
{
	public CDirector(Address ptr)
	{
		return view_as<CDirector>(ptr);
	}
	public bool RestartTimerHasStarted()
	{
		return view_as<float>(LoadFromAddress(view_as<Address>(this) + view_as<Address>(0x270), NumberType_Int32)) > 0.0;
	}
}

enum struct MapData
{
	bool  bHasTankData;
	float vPos[3];
	int	  minScore;
	int	  maxScore;
}

CDirector TheCDirector;
MapData	  g_sMapData;
Handle	  g_hDelayCheckTimer;
int		  g_iTargetScore;
bool	  g_bTeamUnfreeze;

bool	  g_bL4d2Lib, g_bReadyUp;
bool	  g_bFooterAdded;
int		  g_iFooterIndex;

int		  g_iTempScore;
ConVar	  g_cvDebug, g_cvPassToBotUnlock;

public Plugin myinfo =
{
	name		= "[L4D2] Scavenge Tank Available",
	author		= "Nepkey",
	description = "Spawns a tank once the target score is reached.",
	version		= "1.0",
	url			= "https://github.com/NepkeyNekiko/nepkey_scavenge_practical_plugins"
};

public void OnPluginStart()
{
	LoadTranslations("scavenge_tank.phrases");
	Handle hConfig = LoadGameConfigFile(GameDataFile);
	if (!hConfig)
	{
		SetFailState("Gamedata '%s.txt' missing or corrupt.", GameDataFile);
	}

	Address address = GameConfGetAddress(hConfig, CDirectorAddress);
	if (address == Address_Null) SetFailState("Failed to get address of '%s'.", CDirectorAddress);
	TheCDirector = CDirector(address);

	CreateDhookEx(hConfig, IncrementTeamScoreFunction, true, OnScavengeIncrementScore);
	CreateDhookEx(hConfig, UnfreezeTeamFunction, true, OnScavengeUnfreezeTeam);
	delete hConfig;

	HookEvent("player_death", OnPlayerDeath);
	HookEvent("round_start", OnRoundStart);
	HookEvent("player_left_start_area", OnPlayerLeftStartArea, EventHookMode_PostNoCopy);
	HookEvent("player_bot_replace", OnTankPassToBot);

	RegConsoleCmd("sm_tank", PrintTankToClient);
	RegConsoleCmd("sm_voteboss", VoteTank);
	RegConsoleCmd("sm_votetank", VoteTank);

	g_cvDebug			= CreateConVar("scavenge_tank_debug", "0");
	g_cvPassToBotUnlock = CreateConVar("scavenge_tank_ai_unlock", "1");
}

public void OnLibraryAdded(const char[] sName)
{
	if (StrEqual(sName, "l4d2lib")) g_bL4d2Lib = true;
	if (StrEqual(sName, "readyup")) g_bReadyUp = true;
	// if (StrEqual(sName, "left4dhooks")) g_bL4dHooks = true;
}

public void OnLibraryRemoved(const char[] sName)
{
	if (StrEqual(sName, "l4d2lib")) g_bL4d2Lib = false;
	if (StrEqual(sName, "readyup")) g_bReadyUp = false;
	// if (StrEqual(sName, "left4dhooks")) g_bL4dHooks = false;
}

public void OnAllPluginsLoaded()
{
	if (LibraryExists("l4d2lib")) g_bL4d2Lib = true;
	if (LibraryExists("readyup")) g_bReadyUp = true;
	// if (LibraryExists("left4dhooks")) g_bL4dHooks = true;
}

public void OnMapStart()
{
	g_sMapData.bHasTankData = false;
	g_sMapData.vPos			= NULL_VECTOR;
	g_sMapData.minScore		= -1;
	g_sMapData.maxScore		= -1;
}

public void OnMapEnd()
{
	g_bTeamUnfreeze	   = false;
	g_hDelayCheckTimer = null;
}

MRESReturn OnScavengeIncrementScore(Handle hParams)
{
	if (!g_sMapData.bHasTankData) return MRES_Ignored;
	int score = GetScavengeTeamScore(AreTeamsFlipped() ? 1 : 0);
	if (score == g_iTargetScore)
	{
		SetAllScavEntState(true, 0.5);
		if (g_hDelayCheckTimer != null) delete g_hDelayCheckTimer;
		g_hDelayCheckTimer = CreateTimer(0.25, DelayCheckShouldSpawnTank, _, TIMER_FLAG_NO_MAPCHANGE);
	}

	return MRES_Ignored;
}

MRESReturn OnScavengeUnfreezeTeam(Handle hParams)
{
	g_bTeamUnfreeze		 = true;
	KeyValues hKeyValues = InitializeKV(DataFile, "TankDatas");
	if (hKeyValues.GotoFirstSubKey())
	{
		do
		{
			char sSectionName[32], sMapName[32];
			GetCurrentMap(sMapName, sizeof(sMapName));
			hKeyValues.GetSectionName(sSectionName, sizeof(sSectionName));
			if (StrEqual(sSectionName, sMapName))
			{
				g_sMapData.minScore = hKeyValues.GetNum("minscore", -1);
				g_sMapData.maxScore = hKeyValues.GetNum("maxscore", -1);
				hKeyValues.GetVector("tankpos", g_sMapData.vPos, NULL_VECTOR);
				g_sMapData.bHasTankData = !IsNullTankPos(g_sMapData.vPos);
				break;
			}
		}
		while (hKeyValues.GotoNextKey());
	}
	delete hKeyValues;

	if (g_bL4d2Lib)
	{
		float _vPos[3];
		int	  _minScore = -1, _maxScore = -1;
		L4D2_GetMapValueVector("tankpos", _vPos, NULL_VECTOR);
		_minScore = L4D2_GetMapValueInt("minscore", -1);
		_maxScore = L4D2_GetMapValueInt("maxscore", -1);
		if (!IsNullTankPos(_vPos))
		{
			CopyVectors(_vPos, g_sMapData.vPos);
			g_sMapData.bHasTankData = true;
		}
		if (_minScore != -1) g_sMapData.minScore = _minScore;
		if (_maxScore != -1) g_sMapData.maxScore = _maxScore;
	}

	if (g_cvDebug.BoolValue)
	{
		PrintToServer("The map has Tank data? [%s]", g_sMapData.bHasTankData ? "Yes" : "No");
		if (g_sMapData.bHasTankData)
		{
			PrintToServer("Tank will spawn at:[%.2f %.2f %.2f]", g_sMapData.vPos[0], g_sMapData.vPos[1], g_sMapData.vPos[2]);
			PrintToServer("Min score override: %d Max score override: %d", g_sMapData.minScore, g_sMapData.maxScore);
		}
	}

	DrawTargetScore();
	CreateTimer(1.0, DelayUpdateReadyPanel, _, TIMER_FLAG_NO_MAPCHANGE);
	return MRES_Ignored;
}

void OnPlayerDeath(Event e, const char[] n, bool b)
{
	int victim = GetClientOfUserId(e.GetInt("userid"));
	if (IsValidClientIndex(victim) && GetClientTeam(victim) == 3 && IsTank(victim))
	{
		CreateTimer(0.25, DelayUnlockPoints, _, TIMER_FLAG_NO_MAPCHANGE);
	}
}

void OnRoundStart(Event e, const char[] n, bool b)
{
	g_iFooterIndex = -1;
	g_bFooterAdded = false;
	if (g_bTeamUnfreeze)
	{
		if (IsFirstHalfRound())
		{
			DrawTargetScore();
		}
		CreateTimer(1.0, DelayUpdateReadyPanel, _, TIMER_FLAG_NO_MAPCHANGE);
	}
}

void OnPlayerLeftStartArea(Event e, const char[] n, bool b)
{
	PrintTankToAll();
}

void OnTankPassToBot(Event e, const char[] n, bool b)
{
	int uid	   = e.GetInt("bot");
	int client = GetClientOfUserId(uid);
	if (GetClientTeam(client) == 3 && IsTank(client) && g_cvPassToBotUnlock.BoolValue)
	{
		CreateTimer(1.0, DelayUnlockPoints, true, TIMER_FLAG_NO_MAPCHANGE);
	}
}

Action PrintTankToClient(int client, int args)
{
	if (!client || !g_sMapData.bHasTankData) return Plugin_Handled;
	CPrintToChat(client, "%t %T", "TagB", "TankBroadcast", client, g_iTargetScore);
	return Plugin_Handled;
}

Action DelayCheckShouldSpawnTank(Handle timer)
{
	if (!TheCDirector.RestartTimerHasStarted())
	{
		SpawnTank();
	}
	g_hDelayCheckTimer = null;
	return Plugin_Stop;
}

Action DelayUnlockPoints(Handle timer)
{
	if (!HasHumanTankAlive())
	{
		SetAllScavEntState(false, 0.5);
	}
	return Plugin_Stop;
}

Action DelayPrintMsg(Handle timer, bool lock)
{
	CPrintToChatAll("%t %t", "TagA", lock ? "FreezePoint" : "UnfreezePoint");
	return Plugin_Stop;
}

Action DelayUpdateReadyPanel(Handle timer)
{
	if (g_bReadyUp && g_sMapData.bHasTankData)
	{
		if (LibraryExists("readyup"))
		{
			char sBuffer[64];
			FormatEx(sBuffer, sizeof(sBuffer), "Tank: %d P", g_iTargetScore);
			if (!g_bFooterAdded)
			{
				g_iFooterIndex = AddStringToReadyFooter(sBuffer);
				g_bFooterAdded = true;
			}
		}
	}
	return Plugin_Stop;
}

void SpawnTank()
{
	int tank = L4D2_SpawnTank(g_sMapData.vPos, ({ 0.0, 0.0, 0.0 }));
	if (tank > 0)
	{
		L4D2Direct_TryOfferingTankBot(tank, true);
	}
	else
	{
		if (!HasHumanTankAlive())
		{
			SetAllScavEntState(false, 0.6);
		}
		PrintToServer("[Scavenge Tank]try to offer tank but tank is invalid.");
	}
}

void DrawTargetScore()
{
	if (!g_sMapData.bHasTankData) return;
	int max		   = (g_sMapData.maxScore != -1) ? g_sMapData.maxScore : (RoundToCeil(float(GameRules_GetProp("m_nScavengeItemsGoal")) * 0.7));
	int min		   = (g_sMapData.minScore != -1) ? g_sMapData.minScore : 3;
	g_iTargetScore = GetRandomInt(min, max);
}

void PrintTankToAll()
{
	if (!g_sMapData.bHasTankData) return;
	CPrintToChatAll("%t %t", "TagB", "TankBroadcast", g_iTargetScore);
}

Action VoteTank(int client, int args)
{
	if (!client || view_as<float>(LoadFromAddress(view_as<Address>(TheCDirector) + view_as<Address>(352), NumberType_Int8))) return Plugin_Handled;
	if (!IsFirstHalfRound())
	{
		CPrintToChat(client, "%T", "RefuseRequest", client);
		return Plugin_Handled;
	}
	if (args != 1)
	{
		CPrintToChat(client, "%T", "Useage", client);
		return Plugin_Handled;
	}
	g_iTempScore = GetCmdArgInt(1);
	char info[64];
	FormatEx(info, 64, "将出克桶数设置为 %d ?", g_iTempScore);
	CPrintToChatAll("%t %t", "TagB", "SetTankPoint", client, g_iTempScore);
	s_CallVote(client, info, OnVotePass);
	return Plugin_Handled;
}

void OnVotePass(Handle vote, int num_votes, int num_clients, const int[][] client_info, int num_items, const int[][] item_info)
{
	if (IsVotePass(vote, num_votes, num_clients, client_info, num_items, item_info))
	{
		g_iTargetScore = g_iTempScore;
		g_iTempScore   = 0;
		if (LibraryExists("readyup"))
		{
			char sBuffer[64];
			FormatEx(sBuffer, sizeof(sBuffer), "Tank: %d P", g_iTargetScore);
			if (!g_bFooterAdded)
			{
				g_bFooterAdded = true;
				g_iFooterIndex = AddStringToReadyFooter(sBuffer);
			}
			else
			{
				EditFooterStringAtIndex(g_iFooterIndex, sBuffer);
			}
		}
	}
}

stock void CreateDhookEx(Handle hGamedata, const char[] dhookName, bool post, DHookCallback callback)
{
	Handle hDetour = DHookCreateFromConf(hGamedata, dhookName);
	if (!hDetour) SetFailState("Failed to find '%s' signature.", dhookName);
	if (!DHookEnableDetour(hDetour, post, callback))
		SetFailState("Failed to detour '%s'.", dhookName);
	delete hDetour;
}

stock int GetScavengeTeamScore(int teamIndex, int round = -1)
{
	int _round = round;
	if (!(1 <= _round <= 5))
	{
		_round = GameRules_GetProp("m_nRoundNumber");
	}
	if ((2 * (_round - 1)) + teamIndex < 0)
	{
		return 0;
	}
	return GameRules_GetProp("m_iScavengeTeamScore", _, (2 * (_round - 1)) + teamIndex);
}

stock bool AreTeamsFlipped()
{
	return view_as<bool>(GameRules_GetProp("m_bAreTeamsFlipped"));
}

stock void SetAllScavEntState(bool lock, float printDelay = 0.1)
{
	bool stateChanged = false;
	int	 ent		  = -1;
	while ((ent = FindEntityByClassname(ent, "point_prop_use_target")) != -1)
	{
		if (IsValidEntity(ent))
		{
			bool locked	 = !view_as<bool>(LoadFromAddress(GetEntityAddress(ent) + view_as<Address>(0x44C), NumberType_Int8));
			stateChanged = (lock != locked);
			AcceptEntityInput(ent, lock ? "deactivate" : "activate");
		}
	}
	if (stateChanged)
	{
		CreateTimer(printDelay, DelayPrintMsg, lock, TIMER_FLAG_NO_MAPCHANGE);
	}
}

stock bool HasHumanTankAlive()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i) && IsTank(i) && IsPlayerAlive(i))
		{
			return true;
		}
	}
	return false;
}

stock KeyValues InitializeKV(const char[] path, const char[] keyname)
{
	char sPath[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, sPath, sizeof(sPath), path);
	KeyValues kv = new KeyValues(keyname);
	kv.SetEscapeSequences(true);
	kv.ImportFromFile(sPath);
	return kv;
}

stock void CopyVectors(float origin[3], float result[3])
{
	result[0] = origin[0];
	result[1] = origin[1];
	result[2] = origin[2];
}

stock bool IsFirstHalfRound()
{
	return !GameRules_GetProp("m_bInSecondHalfOfRound");
}

stock bool IsNullTankPos(const float vec[3])
{
	return vec[0] == 0.0 && vec[1] == 0.0 && vec[02] == 0.0;
}

// 投票相关
public bool s_CallVote(int iClient, const char[] info, BuiltinVoteHandler votes)
{
	if (GetClientTeam(iClient) == 1)	//禁止旁观发起投票
	{
		return false;
	}
	if (!IsBuiltinVoteInProgress())
	{
		int[] iPlayers	= new int[MaxClients];
		int iNumPlayers = 0;
		for (int i = 1; i <= MaxClients; i++)
		{
			if (!IsClientInGame(i) || IsFakeClient(i) || GetClientTeam(i) == 1)
			{
				continue;
			}

			iPlayers[iNumPlayers++] = i;
		}

		char playername[32];
		GetClientName(iClient, playername, sizeof(playername));
		Handle private_fs_hVote = CreateBuiltinVote(s_VoteActionHandler, BuiltinVoteType_Custom_YesNo, BuiltinVoteAction_Cancel | BuiltinVoteAction_VoteEnd | BuiltinVoteAction_End);
		SetBuiltinVoteArgument(private_fs_hVote, info);
		SetBuiltinVoteInitiator(private_fs_hVote, iClient);					//设置投票发起者
		SetBuiltinVoteResultCallback(private_fs_hVote, votes);				//设置投票产生结果后执行的函数
		DisplayBuiltinVote(private_fs_hVote, iPlayers, iNumPlayers, 20);	//设置投票参加对象
		FakeClientCommand(iClient, "Vote Yes");								//默认发起投票的玩家同意该投票
		return true;
	}
	return false;
}

public void s_VoteActionHandler(Handle vote, BuiltinVoteAction action, int param1, int param2)
{
	switch (action)
	{
		case BuiltinVoteAction_End:
		{
			delete vote;
		}
		case BuiltinVoteAction_Cancel:
		{
			DisplayBuiltinVoteFail(vote, view_as<BuiltinVoteFailReason>(param1));
		}
	}
}

public bool IsVotePass(Handle vote, int num_votes, int num_clients, const int[][] client_info, int num_items, const int[][] item_info)
{
	int iYes = 0;
	int iNo	 = 0;
	for (int i = 0; i < num_clients; i++)
	{
		int client = client_info[i][BUILTINVOTEINFO_CLIENT_INDEX];
		int item   = client_info[i][BUILTINVOTEINFO_CLIENT_ITEM];
		if (item == 0 && IsValidClientIndex(client) && IsClientInGame(client) && IsAdmin(client))
		{
			DisplayBuiltinVoteFail(vote, BuiltinVoteFail_Loses);
			return false;
		}
		switch (item)
		{
			case 0: iNo++;
			case 1: iYes++;
		}
	}
	if (iYes > iNo)
	{
		DisplayBuiltinVotePass(vote, "Vote was passed...");
		return true;
	}
	else
	{
		DisplayBuiltinVoteFail(vote, BuiltinVoteFail_Loses);
		return false;
	}
}

stock bool IsAdmin(int client)
{
	return GetUserFlagBits(client) > 0;
}