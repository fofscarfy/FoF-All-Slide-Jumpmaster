#include <sourcemod>

#define PLAYERINFO_SLIDE (1 << 20)
#define PLAYERINFO_JUMPMASTER (1 << 21)
#define SLIDE_OR_JUMPMASTER (PLAYERINFO_SLIDE | PLAYERINFO_JUMPMASTER)
#define FLUB_TIME 0.1

public Plugin myinfo = {
    name = "AllSlideJumpmaster",
    author = "Scarfy",
    description = "Gives everyone slide and jumpmaster.",
    version = "0.1.1",
    url = "https://example.com"
};

ConVar g_enabled;
int g_sjm[MAXPLAYERS + 1];

public void OnClientPutInServer(int client) {
    if (!g_enabled.BoolValue) return;
    g_sjm[client] = SLIDE_OR_JUMPMASTER;
}

public void OnPluginStart() {
    g_enabled = CreateConVar("sm_asj_enabled", "0", "Enables all spawning with jumpmaster and slide.");

    HookConVarChange(g_enabled, InitializeSJM);
    HookEvent("player_spawn", OnPlayerSpawn, EventHookMode_Post);

    InitializeSJM(null, "", "");
}

public void InitializeSJM(ConVar enabled, const char[] oldValue, const char[] newValue) {
    if (!g_enabled.BoolValue) return;
    for (int i = 1; i < MaxClients; i++) {
        g_sjm[i] = SLIDE_OR_JUMPMASTER;
        CreateTimer(FLUB_TIME, GiveSlideJumpmaster, EntIndexToEntRef(i));
    }
}

public Action OnPlayerSpawn(Event event, char[] name, bool dontBroadcast) {
    if (!g_enabled.BoolValue) {
        return Plugin_Continue;
    }

    int ent = GetClientOfUserId(event.GetInt("userid"));
    CreateTimer(FLUB_TIME, GiveSlideJumpmaster, EntIndexToEntRef(ent));

    return Plugin_Continue;
}

public void GiveSlideJumpmaster(Handle timer, int entref) {
    int client = EntRefToEntIndex(entref);
    if (client == -1) return;

    int playerInfo = GetEntProp(client, Prop_Send, "m_nPlayerInfo");
    SetEntProp(client, Prop_Send, "m_nPlayerInfo", (playerInfo & ~SLIDE_OR_JUMPMASTER) | g_sjm[client]);
}

public Action OnClientSayCommand(int client, const char[] command, const char[] sArgs)
{
    // If not speaking
    if (StrContains(command, "say", true) == -1) return Plugin_Continue;
    char args[2][64];
    int n_args = ExplodeString(sArgs, " ", args, sizeof(args), sizeof(args[0]));

    // If not correct command
    int opt = StrEqual(args[0], "!jumpmaster") ? PLAYERINFO_JUMPMASTER : StrEqual(args[0], "!slide") ? PLAYERINFO_SLIDE : 0;
    if (opt == 0) return Plugin_Continue;

    if (n_args == 1) {
        // Toggle
        g_sjm[client] ^= opt;
        if (g_sjm[client] & opt) opt |= 1;
    } else if (StrEqual(args[1], "0") || StrEqual(args[1], "off") || StrEqual(args[1], "false")) {
        // Disable
        g_sjm[client] &= ~opt;
    } else if (StrEqual(args[1], "1") || StrEqual(args[1], "on") || StrEqual(args[1], "true")) {
        // Enable
        g_sjm[client] |= opt;
        opt |= 1;
    }
    
    switch (opt) {
        case (PLAYERINFO_SLIDE):
            PrintToChat(client, "Slide is now disabled.");
        case (PLAYERINFO_SLIDE | 1):
            PrintToChat(client, "Slide is now enabled.");
        case (PLAYERINFO_JUMPMASTER):
            PrintToChat(client, "Jumpmaster is now disabled.");
        case (PLAYERINFO_JUMPMASTER | 1):
            PrintToChat(client, "Jumpmaster is now enabled.");
    }

    CreateTimer(FLUB_TIME, GiveSlideJumpmaster, EntIndexToEntRef(client));

    return Plugin_Handled;
}