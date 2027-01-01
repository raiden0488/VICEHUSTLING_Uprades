/*
 * Drug Inventory Helper - native VISE plugin (bin\plugins\drug-inv.asi), GTA VI Xbox Series 1.0.2.1.
 *
 * VISE scripts can only pass plain numbers to the game, and taking an item out of an
 * inventory (or putting one in) needs more than that. This plugin does just those two jobs
 * for the drug dealer script (bin\scripts\drug_dealer.luau). The script asks by writing one
 * line to bin\vise.log:
 *
 *     drug_dealer: INV R <item hash, 8 hex> <quantity> <ped handle, 32 hex> <attempt>
 *     drug_dealer: INV A <item hash, 8 hex> <quantity> <ped handle, 32 hex> <attempt>
 *
 * R removes that many of the item from the ped's inventory, A adds them. The script checks
 * the result itself (the carried count changes) and asks again with the next attempt number
 * if nothing happened; each attempt tries one variant only, so nothing is ever done twice.
 * R may end with one more number, the count the ped carries: the item table also holds
 * stacks stored elsewhere, and this picks the carried one.
 *
 * For the Plug (bin\scripts\drug_plug.luau) there are two more:
 *
 *     drug_dealer: INV B <item hash> <quantity> <ped handle> <total price in dollars>
 *     drug_dealer: INV Q <any hash>  1          <ped handle> 0
 *
 * B is a purchase: if the ped carries the cash, the items are added and the cash is taken
 * (only the cash carried, never the ped's other balances). Q only writes the ped's cash to
 * the log.
 * Cash itself is an item too (hash 7c407083), so "A 7c407083 <dollars> ..." pays the ped.
 * 0.17.9: "P 7c407083 <dollars> <ped handle> 0" is a payment for nothing the ped can carry (a
 * police pay-off, a lawyer: drug_plug.luau): the dollars are taken from the cash carried, all
 * or nothing. The script sees the cash go down. Key code 0x86 is "down" all the time in a
 * plugin that does this.
 * "D <any hash> 1 <ped handle> 0" writes every item of the ped's inventories to
 * bin\scripts\.data\drug_inv_dump.txt (for working out how the game stores things).
 *
 * Loose drugs (Weed, Cocaine, ...) only fit while the ped carries a Stash Bag (8c703474); the
 * game removes the bag when it is empty. Packed ones (Joint, baggies) need no bag.
 *
 * And the Plug's body:
 *
 *     drug_dealer: PLUG S <x> <y> <z> <heading in degrees> <model hash, 16 hex>
 *     drug_dealer: PLUG D
 *
 * S puts the Plug's ped at that spot unless he is already standing somewhere; D removes him.
 * He is created the way the Menyoo DX12 menu creates its neutral peds (same routines, same
 * order), then told to stand still through the game's own script commands. What happens to
 * him is also kept in bin\scripts\.data\drug_plug_ped.log, which outlives the session.
 * Each step is noted on disk just before it runs. If the game closes in the middle of one,
 * the next session reads which and leaves that step out (or, for a step he cannot exist
 * without, leaves him out for good: delete bin\scripts\.data\drug_plug_ped.skip to retry;
 * a customer is given one more go first).
 *
 * And the customer at a drop-off (bin\scripts\drug_dropoff.luau), made the same way:
 *
 *     drug_dealer: CUST S <x> <y> <z> <heading in degrees> <model hash, 16 hex>
 *     drug_dealer: CUST W
 *     drug_dealer: CUST D
 *     drug_dealer: CUST V <vehicle handle, 32 hex> <seat: 0 = front passenger, 1, 2 = the back>
 *
 * S puts a customer there (asked again, it keeps the one it has; asked for another spot, the
 * old one walks off first). W ends the meeting: he may move again, wanders off, and is taken
 * out of the world about two minutes later. D removes him at once. A customer can be hurt.
 * V sends him to the car you sit in: he jogs over and gets into that seat; W then makes him
 * get out before he wanders off.
 *
 * And the sale itself, the way the game deals with a ped: hold the left trigger to lock on to
 * the customer and press Triangle / Y on the prompt that appears ("Selling by locking on", further
 * down). The script asks for key code 0x97 while a hand-over is possible and gets "down" once
 * when it was done; 0x98 is "down" while this plugin can tell a lock-on at all (and a customer
 * can be made); 0x99 is "down" while no customer will be made.
 *     drug_dealer: CUST P <control, 8 hex> <mode> <attributes, hex> <text>
 * says what that prompt is like.
 *
 * Engine routines and their call shapes are the ones the Menyoo DX12 menu uses for its own
 * give/remove item features (rvas.json schema 32); the ped lookup is the game's own
 * handle-to-entity routine, as called by INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED.
 * Every call into the game is guarded: after anything unexpected the plugin goes idle.
 * A fault while making a ped only stops that kind of ped for the session (buying, selling
 * and the kitchen go on), and where it happened is written to the log.
 *
 * A ped's model is asked for with the plain streaming request and then polled. The game's
 * request_model_by_id does the same request but, when the model is not in memory yet, also
 * runs a wait-for-loading loop from inside the caller; called from a plugin tick that loop
 * faulted once (7 Dec 2026, a customer's model asked for a second time). It is only used
 * as a fallback now, when the plain request has not brought the model in after some seconds.
 *
 * And the controller, for the menu (bin\scripts\drug_menu.luau). Scripts can only ask whether a
 * key is down: vise.input.is_key_down(vk) in vise-luau.asi calls GetAsyncKeyState through a
 * pointer it keeps in its own data. Once a script has asked for a key, this plugin puts its own
 * routine in that place: it answers Windows' gamepad key codes (VK_GAMEPAD_A 0xC3 to
 * VK_GAMEPAD_RIGHT_THUMBSTICK_BUTTON 0xD2) from XInput, all four pads together, and passes every
 * other key on to Windows. The swap is only made if the pointer found there is user32's
 * GetAsyncKeyState, so another build of vise-luau.asi is left alone (no controller then, and a
 * line in the log). 0.13.2: a VISE update moved that place (0x13EF00 -> 0x156F58 in VISE 0.3.2)
 * and the scripts lost the controller and every answer of this plugin's; the place is now
 * looked for in vise-luau.asi's own code (where it stores what it asked for by the name
 * "GetAsyncKeyState"), the two known places only as a fallback. Besides the pads XInput shows, a DualSense is read directly (see further
 * down); key code 0xD9 answers "down" while the pad last used is that one, so the scripts can
 * name its buttons. Any other pad larp reads through its built-in SDL alone is not seen here.
 *
 * Build (x64 MSVC):  cl /LD /O2 /W3 drug_inv.c /Fe:drug-inv.asi
 * Install: copy drug-inv.asi to bin\plugins\  (loaded when the game starts)
 */
#include <windows.h>
#include <intrin.h>
#include <setupapi.h>
#include <hidsdi.h>
#include <wctype.h>
#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

#pragma comment(lib, "user32.lib")     /* 0.28.1: GetDesktopWindow */
#pragma comment(lib, "setupapi.lib")   /* finding the DualSense among the HID devices */
#pragma comment(lib, "hid.lib")

/* ---- VISE plugin ABI 1.1 (layout as used by the bundled hello.asi) ---- */
typedef struct { const char *ptr; size_t len; } Str;
typedef struct Host {
    uint32_t struct_size;          /* >= 0x58 */
    uint16_t abi_major, abi_minor; /* 1, >= 1 */
    void    *ctx;
    void   (*log)(void *ctx, uint32_t level, const Str *msg);   /* level 2 = info */
    int    (*register_tick)(void *ctx, void (*cb)(void *user), void *user, uint64_t *out_handle);
    /* 0.57.0: the rest of VISE's host table up to its events (ABI 1.3, struct_size >= 0x70). A
     * 16-byte string view "by value" is a pointer to it in the x64 calling convention. */
    void    *unregister_tick, *query_capability, *register_ui, *unregister_ui;      /* +0x20 */
    void    *invoke_native, *invoke_interface, *resolve_native_name;                /* +0x40 */
    void    *is_menu_open, *target_image;                                           /* +0x58 */
    int    (*subscribe_event)(void *ctx, const Str *name, void (*fn)(void *user, const Str *name, const Str *payload_json),
                              void *user, uint64_t *out_handle);                    /* +0x68 */
} Host;
typedef struct { uint32_t struct_size, abi; Str name, version, author; } Info;

/* ---- Game build 1.0.2.1 ---- */
#define BUILD_TIMESTAMP   0x6AF783D4u
#define BUILD_IMAGE_SIZE  184995840u

#define RVA_INV_INVALID_TX_ID     0x0ab3cd80ull
#define RVA_FN_HANDLE_TO_ENTITY   0x0526e340ull   /* script handle (16 bytes) -> entity */
#define RVA_FN_GET_PED_INVENTORY  0x050ab0d0ull
#define RVA_FN_GET_PED_INV_ALT    0x004dd470ull
#define RVA_FN_ADD_ITEM_DIRECT    0x02ec47e0ull   /* inv_add_item_direct_slot */
#define RVA_FN_REMOVE_BY_GUID     0x0114a4c0ull   /* inv_remove_item_by_guid  */

#define RVA_PED_POOL             0x0abb6918ull
#define RVA_FN_MODEL_ID          0x000bf810ull   /* get_model_id_from_hash64 */
#define RVA_FN_REQUEST_MODEL     0x03b25440ull   /* request_model_by_id (fallback only: it can wait inside the game) */
#define RVA_FN_REQUEST_PLAIN     0x007a0f90ull   /* the request request_model_by_id makes, without its wait */
#define RVA_REQUEST_ASKER        0x0aaeb6ecull   /* what request_model_by_id passes as the asker */
#define RVA_FN_MODEL_LOADED      0x03b254c0ull   /* has_model_loaded */
#define RVA_FN_RELEASE_MODEL     0x052d56f0ull   /* release_model_request */
#define RVA_FN_PED_PARAMS        0x009ac2e0ull   /* ped_params_ctor */
#define RVA_FN_CREATE_PED        0x03b6a750ull   /* create_ped_direct */
#define RVA_FN_RANDOM_VARIATION  0x0128ac60ull   /* set_ped_random_variation */
#define RVA_FN_ADD_TO_WORLD      0x00cb5900ull   /* add_ped_to_world */
#define RVA_FN_METAPED_DATA      0x00fe83b0ull   /* get_ped_metaped_data */
#define RVA_FN_PICK_OUTFIT       0x0075f0e0ull   /* pick_random_metaped_outfit */
#define RVA_FN_APPLY_OUTFIT      0x02797ae0ull   /* stream_and_apply_metaped_outfit */
#define RVA_FN_RESET_ALPHA       0x03c28c50ull   /* reset_entity_alpha */
#define RVA_FN_DAMAGE_COMP       0x0157b710ull   /* get_or_create_damage_proof_comp */
#define RVA_FN_DAMAGE_FLAG       0x003dd960ull   /* set_damage_proof_comp_flag */
#define RVA_FN_CLEAR_TASKS       0x044f7690ull   /* clear_ped_tasks */
#define RVA_FN_DESTROY_ENTITY    0x009ea7e0ull   /* destroy_entity */
#define RVA_FN_SCRIPT_HANDLE     0x002a6520ull   /* get_script_handle_for_entity(ent, out16, 2) */
/* Script command handlers: void handler(NativeCtx *) */
#define RVA_NAT_STAND_STILL      0x044c84e0ull   /* TASK::TASK_STAND_STILL(ped, ms) */
#define RVA_NAT_BLOCK_EVENTS     0x04bd5cb0ull   /* PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS(ped, on) */
#define RVA_NAT_KEEP_TASK        0x04bd95e0ull   /* PED::SET_PED_KEEP_TASK(ped, on) */
#define RVA_NAT_MISSION_ENTITY   0x03c12f00ull   /* ENTITY::SET_ENTITY_AS_MISSION_ENTITY(ent, a, b) */
#define RVA_NAT_ENTITY_COORDS    0x03c09d00ull   /* ENTITY::GET_ENTITY_COORDS(ent, alive) -> 4 floats */
#define RVA_NAT_WANDER           0x044ca780ull   /* TASK::TASK_WANDER_STANDARD(ped, float, int) */
/* TASK::TASK_ENTER_VEHICLE(ped, vehicle, time limit ms, seat, pace, options). Read from the game's
 * code: the time limit must be -1 or above 0; the seat is -1 for the driver's, 0 for the front
 * passenger's and so on (-2 = any); the options are bits, bit 0 = pick it up again if interrupted. */
#define RVA_NAT_ENTER_VEHICLE    0x04bfa020ull
#define RVA_NAT_LEAVE_ANY_VEHICLE 0x044c7440ull  /* TASK::TASK_LEAVE_ANY_VEHICLE(ped, delay, options) */
#define RVA_NAT_IN_ANY_VEHICLE   0x04bf5e90ull   /* PED::IS_PED_IN_ANY_VEHICLE(ped, bool) -> bool */

#define OFF_PED_ENTITY_ID   0x9c
#define OFF_ENTITY_MODEL    0x20
#define OFF_MODEL_ID        0x5c
#define OFF_ITEM_DEF        0x38
#define OFF_DEF_HASH        0x08
#define OFF_ITEM_QUANTITY   0x18
#define OFF_ITEM_SLOT       0x40

#define HASH_CASH     0x7c407083u
#define SLOT_CARRIED  0xf8248dc6u   /* the cash the ped carries: what the game counts and adds to */
#define MAX_CASH      64            /* 0.28.3: was 8; a player's 8 stacks of $1.5M filled it and hid the wallet */
#define CASH_SEARCH   12            /* 0.28.3: slots tried together when matching the game's count */

#define REASON_ADD_ITEM       0xbc9403c8u
#define REASON_GIVE_LOADOUT   0x066532ddu
#define REASON_WEAPON_ADD     0xe5191663u
#define REASON_REMOVE_WEAPON  0x8f86de4fu

#define MARKER      "drug_dealer: INV "
#define MARKER_LEN  (sizeof(MARKER) - 1)
#define PLUG_MARKER      "drug_dealer: PLUG "
#define PLUG_MARKER_LEN  (sizeof(PLUG_MARKER) - 1)
#define COOK_MARKER      "drug_dealer: COOK "   /* 0.42.0; the same length as the others */
#define CUST_MARKER      "drug_dealer: CUST "
#define CUST_MARKER_LEN  (sizeof(CUST_MARKER) - 1)
#define MARK_MARKER      "drug_dealer: MARK "
#define MARK_MARKER_LEN  (sizeof(MARK_MARKER) - 1)
#define UNBL_MARKER      "drug_dealer: UNBL "   /* 0.32.0 */
#define UNBL_MARKER_LEN  (sizeof(UNBL_MARKER) - 1)
static void handle_unbl(const char *m);
#define ICON_MARKER      "drug_dealer: ICON "   /* 0.43.0 */
#define ICON_MARKER_LEN  (sizeof(ICON_MARKER) - 1)
#define WORK_MARKER      "drug_dealer: WORK "   /* 0.44.0 */
#define WORK_MARKER_LEN  (sizeof(WORK_MARKER) - 1)
static void handle_icon(const char *m);
#define PROP_MARKER      "drug_dealer: PROP "   /* 0.41.0 */
#define WEAR_MARKER      "drug_dealer: WEAR "   /* 0.50.0 */
#define WEAR_MARKER_LEN  (sizeof(WEAR_MARKER) - 1)
#define PROP_MARKER_LEN  (sizeof(PROP_MARKER) - 1)
static void handle_prop(const char *m);
static void prop_step(void);
#define NAVI_MARKER      "drug_dealer: ROUT "   /* 0.15.0 heard "NAVI": the scripts of that day are not answered */
#define NAVI_MARKER_LEN  (sizeof(NAVI_MARKER) - 1)
#define RISK_MARKER      "drug_dealer: RISK "
#define RISK_MARKER_LEN  (sizeof(RISK_MARKER) - 1)
#define CREW_MARKER      "drug_dealer: CREW "
#define CREW_MARKER_LEN  (sizeof(CREW_MARKER) - 1)

typedef struct { uint64_t inv; uint8_t guid[16]; int64_t qty; bool found, exact; } Found;
typedef struct { uint64_t inv, item; uint8_t guid[16]; int64_t value; uint32_t slot; } Cash;

static const Host *H;
static HMODULE  g_self;
static int      g_state;          /* 0 = waiting for the game, 1 = ready, -1 = disabled */
static uint64_t g_base;
static uint32_t g_tick;
static HANDLE   g_log = INVALID_HANDLE_VALUE;
static LONGLONG g_log_pos;
static wchar_t  g_log_path[MAX_PATH * 2];
static char     g_line[512];
static size_t   g_line_len;

/* 0.58.2: milliseconds on the high-resolution clock (how long making a ped takes, step by step). */
static double ms_now(void) {
    static LARGE_INTEGER f;
    LARGE_INTEGER c;
    if (f.QuadPart == 0) QueryPerformanceFrequency(&f);
    QueryPerformanceCounter(&c);
    return (double)c.QuadPart * 1000.0 / (double)f.QuadPart;
}
static double g_note_ms;        /* the note's file work since it was last set to 0 */
static double g_make_ms[4];     /* this session: peds made, their total ms, the longest, ms in the note */

static void logf_(const char *fmt, ...) {
    char buf[360];
    Str s;
    int n;
    va_list ap;
    if (!H || !H->log) return;
    memcpy(buf, "drug_inv: ", 10);
    va_start(ap, fmt);
    n = vsnprintf(buf + 10, sizeof buf - 10, fmt, ap);
    va_end(ap);
    if (n < 0) return;
    s.ptr = buf;
    s.len = strlen(buf);
    H->log(H->ctx, 2, &s);
}

static void disable(const char *why) {
    g_state = -1;
    logf_("disabled: %s", why);
}

/* What a caught fault was and where: for the log line that follows it. */
static uint32_t g_fault_code;
static uint64_t g_fault_at;
static int fault_note(EXCEPTION_POINTERS *info) {
    g_fault_code = info && info->ExceptionRecord ? (uint32_t)info->ExceptionRecord->ExceptionCode : 0;
    g_fault_at = info && info->ExceptionRecord ? (uint64_t)info->ExceptionRecord->ExceptionAddress : 0;
    return EXCEPTION_EXECUTE_HANDLER;
}

/* Reads never fault: a bad address just fails. */
static bool rd(uint64_t addr, void *dst, size_t len) {
    SIZE_T got = 0;
    return addr > 0x10000 && ReadProcessMemory(GetCurrentProcess(), (LPCVOID)addr, dst, len, &got) && got == len;
}
static uint64_t rd64(uint64_t a) { uint64_t v = 0; return rd(a, &v, 8) ? v : 0; }
static uint32_t rd32(uint64_t a) { uint32_t v = 0; return rd(a, &v, 4) ? v : 0; }

/* The game image is not a normal module here: find it by its header, as VISE does. */
static uint64_t find_game(void) {
    MEMORY_BASIC_INFORMATION mbi;
    uint8_t *p = NULL;
    while (VirtualQuery(p, &mbi, sizeof mbi) == sizeof mbi) {
        uint8_t *next = (uint8_t *)mbi.BaseAddress + mbi.RegionSize;
        if (mbi.State == MEM_COMMIT && mbi.BaseAddress == mbi.AllocationBase && mbi.RegionSize >= 0x1000
            && !(mbi.Protect & (PAGE_GUARD | PAGE_NOACCESS))) {
            uint8_t hdr[0x400];
            uint32_t lfanew, stamp, size;
            if (rd((uint64_t)mbi.BaseAddress, hdr, sizeof hdr) && hdr[0] == 'M' && hdr[1] == 'Z') {
                memcpy(&lfanew, hdr + 0x3c, 4);
                if (lfanew > 0 && lfanew < sizeof hdr - 0x58) {
                    memcpy(&stamp, hdr + lfanew + 8, 4);
                    memcpy(&size, hdr + lfanew + 0x50, 4);
                    if (stamp == BUILD_TIMESTAMP && size == BUILD_IMAGE_SIZE) return (uint64_t)mbi.BaseAddress;
                }
            }
        }
        if (next <= p) break;
        p = next;
    }
    return 0;
}

/* ---- Guarded calls into the game ---- */
typedef uint64_t (*FnHandleToEntity)(const uint64_t *handle2);
typedef uint64_t (*FnGetInv)(uint32_t ent_id);
typedef void     (*FnAddDirect)(uint64_t inv, uint32_t *tx, uint32_t hash, int64_t qty, uint32_t reason, const uint8_t *flags16);
typedef void     (*FnRemoveGuid)(uint64_t inv, uint32_t *tx, const uint8_t *guid16, int64_t qty, uint32_t reason);

static bool call_entity(const uint64_t *handle2, uint64_t *out) {
    __try { *out = ((FnHandleToEntity)(g_base + RVA_FN_HANDLE_TO_ENTITY))(handle2); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}
static bool call_get_inv(uint64_t rva, uint32_t ent_id, uint64_t *out) {
    __try { *out = ((FnGetInv)(g_base + rva))(ent_id); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}
static bool call_add(uint64_t inv, uint32_t *tx, uint32_t hash, int64_t qty, uint32_t reason, const uint8_t *flags) {
    __try { ((FnAddDirect)(g_base + RVA_FN_ADD_ITEM_DIRECT))(inv, tx, hash, qty, reason, flags); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}
static bool call_remove(uint64_t inv, uint32_t *tx, const uint8_t *guid, int64_t qty, uint32_t reason) {
    __try { ((FnRemoveGuid)(g_base + RVA_FN_REMOVE_BY_GUID))(inv, tx, guid, qty, reason); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}

/* ---- Inventories of a ped ---- */
static int collect_inventories(uint64_t ped, uint64_t invs[3]) {
    int n = 0;
    uint32_t ent_id = rd32(ped + OFF_PED_ENTITY_ID);
    uint64_t inv = 0;
    if (ent_id == 0) return 0;
    if (!call_get_inv(RVA_FN_GET_PED_INVENTORY, ent_id, &inv)) { disable("get_ped_inventory faulted"); return 0; }
    if (inv > 0x10000) invs[n++] = inv;
    inv = 0;
    if (!call_get_inv(RVA_FN_GET_PED_INV_ALT, ent_id, &inv)) { disable("get_ped_inv_alt faulted"); return 0; }
    if (inv > 0x10000) {
        uint64_t sub;
        if (n == 0 || invs[0] != inv) invs[n++] = inv;
        sub = rd64(inv + 0x198);
        if (sub > 0x10000 && n < 3) {
            bool dup = false;
            for (int i = 0; i < n; i++) dup = dup || invs[i] == sub;
            if (!dup) invs[n++] = sub;
        }
    }
    return n;
}

/* Walks one inventory item table: groups of 0x190 bytes = 16 control bytes + 16 slots of
 * (guid 16 bytes, item pointer). Looks for an item with the wanted hash; with a hint (the
 * count the ped carries) it prefers the stack of exactly that size over the first one. */
static void scan_table(uint64_t inv, uint32_t groups, uint64_t table, uint32_t want, int64_t hint, Found *out) {
    uint8_t grp[0x190];
    if (out->exact || groups == 0 || groups > 4096 || table <= 0x10000) return;
    for (uint32_t g = 0; g < groups; g++) {
        if (!rd(table + (uint64_t)g * 0x190, grp, sizeof grp)) break;
        for (int s = 0; s < 16; s++) {
            const uint8_t *slot = grp + 0x10 + s * 0x18;
            uint64_t item_ptr, def;
            int64_t qty = 0;
            bool zero = true;
            if (grp[s] & 0x80) continue;
            memcpy(&item_ptr, slot + 0x10, 8);
            for (int b = 0; b < 16; b++) zero = zero && slot[b] == 0;
            if (item_ptr <= 0x10000 || zero) continue;
            def = rd64(item_ptr + OFF_ITEM_DEF);
            if (def <= 0x10000 || rd32(def + OFF_DEF_HASH) != want) continue;
            rd(item_ptr + OFF_ITEM_QUANTITY, &qty, 8);
            if (qty < 1 || qty > 100000) qty = 1;
            if (out->found && qty != hint) continue;      /* keep the first one unless this is the carried stack */
            out->found = true;
            out->inv = inv;
            out->qty = qty;
            memcpy(out->guid, slot, 16);
            if (hint <= 0 || qty == hint) { out->exact = true; return; }
        }
    }
}

static void find_item(uint64_t ped, uint32_t want, int64_t hint, Found *out) {
    uint64_t invs[3];
    int n = collect_inventories(ped, invs);
    memset(out, 0, sizeof *out);
    for (int i = 0; i < n && !out->exact; i++) {
        uint64_t inner = rd64(invs[i] + 0x10);
        if (inner > 0x10000) scan_table(invs[i], rd32(inner + 0x60), rd64(inner + 0x68), want, hint, out);
        scan_table(invs[i], rd32(invs[i] + 0x10), rd64(invs[i] + 0x18), want, hint, out);
    }
}

/* ---- Cash: every cash item in the table, the carried cash first, then the other balances ---- */
static void scan_cash(uint64_t inv, uint32_t groups, uint64_t table, Cash *out, int *n) {
    uint8_t grp[0x190];
    if (groups == 0 || groups > 4096 || table <= 0x10000) return;
    for (uint32_t g = 0; g < groups; g++) {
        if (!rd(table + (uint64_t)g * 0x190, grp, sizeof grp)) break;
        for (int s = 0; s < 16; s++) {
            const uint8_t *slot = grp + 0x10 + s * 0x18;
            uint64_t item_ptr, def;
            int64_t value = 0;
            bool zero = true, dup = false;
            uint32_t kind;
            int at;
            if (grp[s] & 0x80) continue;
            memcpy(&item_ptr, slot + 0x10, 8);
            for (int b = 0; b < 16; b++) zero = zero && slot[b] == 0;
            if (item_ptr <= 0x10000 || zero) continue;
            def = rd64(item_ptr + OFF_ITEM_DEF);
            if (def <= 0x10000 || rd32(def + OFF_DEF_HASH) != HASH_CASH) continue;
            for (int i = 0; i < *n; i++) dup = dup || out[i].item == item_ptr;
            if (dup || !rd(item_ptr + OFF_ITEM_QUANTITY, &value, 8)) continue;
            if (value < 0 || value > 4000000000ll) continue;
            kind = rd32(item_ptr + OFF_ITEM_SLOT);
            at = *n;
            if (at >= MAX_CASH) {
                /* 0.28.4: full (a player had 64 stacks of $1.5M in one slot, and the wallet was
                 * crowded out again). A slot not in the list yet takes the place of a stack of
                 * the slot with the most stacks, so every slot (the wallet too) is always seen. */
                int most = -1, most_n = 0;
                bool seen = false;
                for (int i = 0; i < MAX_CASH; i++) seen = seen || out[i].slot == kind;
                if (seen) continue;
                for (int i = 0; i < MAX_CASH; i++) {
                    int c = 0;
                    for (int j = 0; j < MAX_CASH; j++) c += out[j].slot == out[i].slot;
                    if (c > most_n) { most_n = c; most = i; }
                }
                if (most < 0 || most_n < 2) continue;
                at = most;
            }
            out[at].inv = inv;
            out[at].item = item_ptr;
            out[at].value = value;
            out[at].slot = kind;
            memcpy(out[at].guid, slot, 16);
            if (at == *n) (*n)++;
        }
    }
}

static int cash_rank(uint32_t slot) { return slot == SLOT_CARRIED ? 0 : 1; }

/* 0.28.2: the cash the game itself counts as carried, sent by the scripts with each purchase,
 * payment and cash check (-1: not known). A player's money was all in another slot (8 stacks
 * of $1.5M in slot 33aff5cf, wallet slot empty), and every buy was refused with "$0 carried". */
static volatile int64_t g_game_cash = -1;
/* 0.58.10 (set 235; a player: "the cook and plugs dont recognize whats in my pockets", cured by an
 * ATM deposit and withdrawal). The scripts send the larger of the game's two counts (the count
 * command's flag off / on); when that number named no set of slots, only the wallet slot f8248dc6
 * paid, whatever else the game counts as cash on you. Now three counts are tried in turn: the
 * larger one (as before), the other one (a seventh number on the line), and the game's own
 * balance of the cash item's pocket pathset (0x96f2de61, what the count command sums, read here
 * at the moment of the deal). g_cash_how says which one named the slots (0 = none: wallet only). */
#define PATHSET_POCKET 0x96f2de61u
static volatile int64_t g_game_cash2 = -1;
static int g_cash_how;
static int64_t g_cash_pocket = -1;
static bool cash_balance(uint64_t inv, uint32_t pathset, int64_t *out);

/* 0.28.2: which cash is carried: the slots whose stacks add up to what the game counts, the
 * wallet slot first. With no count, or no set of slots that adds up to it, the wallet slot
 * alone (as before). Puts the carried stacks first (in their order), returns how many there
 * are, and their sum in *total. */
/* Fork change (not by the mod's author): the ped can hold two stacks under the wallet slot
 * while the game counts only one of them ($19,850 + $20,000 held, $20,000 counted). No sum of
 * whole slots gives that count, and "the wallet slot alone" then charged the stack the game does
 * not show: the money went, the count stayed, and the scripts said "you need $150 in cash".
 * This finds the one wallet stack that is what the game counts: its own balance, read now; the
 * scripts' counts (they can be old) only when that cannot be read. When several stacks hold that
 * amount, the one that was told apart last time, else the last in the list (the counted stack
 * came last each time the two differed in the log this was made from). -1: none. */
static uint64_t g_wallet_item, g_wallet_inv;
static int counted_stack(const Cash *cash, int n, int64_t pocket) {
    int64_t wants[3] = { pocket, -1, -1 };
    int stacks = 0;
    if (pocket < 0) { wants[1] = g_game_cash; wants[2] = g_game_cash2; }
    for (int i = 0; i < n; i++) stacks += cash[i].slot == SLOT_CARRIED;
    if (stacks < 2) return -1;
    for (int w = 0; w < 3; w++) {
        int last = -1, same = 0, known = -1;
        if (wants[w] < 0) continue;
        for (int i = 0; i < n; i++) {
            if (cash[i].slot != SLOT_CARRIED || cash[i].value != wants[w]) continue;
            same++;
            last = i;
            if (cash[i].item == g_wallet_item && cash[i].inv == g_wallet_inv) known = i;
        }
        if (same == 0) continue;
        if (same == 1) { g_wallet_item = cash[last].item; g_wallet_inv = cash[last].inv; }
        return known >= 0 && same > 1 ? known : last;
    }
    return -1;
}

static int carried_cash(Cash *cash, int n, int64_t *total) {
    uint32_t slots[MAX_CASH];
    int64_t sums[MAX_CASH], wants[3] = { g_game_cash, g_game_cash2, -1 };
    Cash tmp[MAX_CASH];
    int g = 0, wallet = -1, best_cost = 1000, m = 0;
    uint64_t best = 0;              /* a bit for each slot (up to 64) */
    for (int i = 0; i < n; i++) {
        int k = 0;
        while (k < g && slots[k] != cash[i].slot) k++;
        if (k == g) { slots[g] = cash[i].slot; sums[g] = 0; g++; }
        sums[k] += cash[i].value;
    }
    for (int k = 0; k < g; k++) if (slots[k] == SLOT_CARRIED) wallet = k;
    g_cash_how = 0;
    g_cash_pocket = -1;
    if (n > 0 && cash[0].inv != 0 && cash_balance(cash[0].inv, PATHSET_POCKET, &wants[2])) g_cash_pocket = wants[2];
    for (int w = 0; w < 3 && best == 0; w++) {
        int64_t want = wants[w];
        if (want <= 0 || want > 4000000000ll) continue;
        /* The wallet's slot is first (find_cash puts it there); at most CASH_SEARCH slots are tried. */
        int tried = g < CASH_SEARCH ? g : CASH_SEARCH;
        for (int mask = 1; mask < (1 << tried); mask++) {
            int64_t sum = 0;
            int cost = 0;
            for (int k = 0; k < tried; k++) if (mask & (1 << k)) { sum += sums[k]; cost++; }
            if (sum != want) continue;
            if (wallet >= 0 && (mask & (1 << wallet))) cost -= 100;   /* the wallet if it can be */
            if (cost < best_cost) { best_cost = cost; best = (uint64_t)mask; }
        }
        if (best != 0) g_cash_how = w + 1;
    }
    if (best == 0) {                /* fork change: one wallet stack of several */
        int at = counted_stack(cash, n, g_cash_pocket);
        if (at >= 0) {
            Cash c = cash[at];
            for (int i = at; i > 0; i--) cash[i] = cash[i - 1];
            cash[0] = c;
            *total = c.value;
            g_cash_how = 4;
            return 1;
        }
    }
    if (best == 0 && wallet >= 0) best = 1ull << wallet;
    *total = 0;
    for (int pass = 0; pass < 2; pass++) {
        for (int i = 0; i < n; i++) {
            int k = 0, in;
            while (slots[k] != cash[i].slot) k++;
            in = (best >> k) & 1;
            if (in != (pass == 0)) continue;
            if (in) *total += cash[i].value;
            tmp[m++] = cash[i];
        }
    }
    memcpy(cash, tmp, sizeof(Cash) * (size_t)n);
    m = 0;
    for (int i = 0; i < n; i++) {
        int k = 0;
        while (slots[k] != cash[i].slot) k++;
        if ((best >> k) & 1) m++;
    }
    return m;
}

static int find_cash(uint64_t ped, Cash *out, int64_t *total) {
    uint64_t invs[3];
    int n = 0, count = collect_inventories(ped, invs);
    *total = 0;
    for (int i = 0; i < count; i++) {
        uint64_t inner = rd64(invs[i] + 0x10);
        if (inner > 0x10000) scan_cash(invs[i], rd32(inner + 0x60), rd64(inner + 0x68), out, &n);
        scan_cash(invs[i], rd32(invs[i] + 0x10), rd64(invs[i] + 0x18), out, &n);
    }
    for (int i = 1; i < n; i++) {           /* small stable sort by rank */
        Cash c = out[i];
        int j = i - 1;
        while (j >= 0 && cash_rank(out[j].slot) > cash_rank(c.slot)) { out[j + 1] = out[j]; j--; }
        out[j + 1] = c;
    }
    for (int i = 0; i < n; i++) *total += out[i].value;
    return n;
}

static bool tx_ok(uint32_t tx) {
    uint32_t invalid = rd32(g_base + RVA_INV_INVALID_TX_ID);
    return tx != 0 && (invalid == 0 || tx != invalid);
}

/* ---- The two jobs ---- */
static void do_remove(uint64_t ped, uint32_t hash, int qty, int attempt, int carried) {
    static const uint32_t reasons[] = { REASON_REMOVE_WEAPON, REASON_ADD_ITEM, REASON_GIVE_LOADOUT };
    __declspec(align(16)) uint8_t guid[16];
    Found f;
    uint32_t tx = 0;
    find_item(ped, hash, carried, &f);
    if (g_state != 1) return;
    if (!f.found) { logf_("remove %08x: the ped does not carry it", hash); return; }
    memcpy(guid, f.guid, 16);
    if (!call_remove(f.inv, &tx, guid, qty, reasons[attempt % 3])) { disable("inv_remove_item_by_guid faulted"); return; }
    logf_("remove %08x x%d (attempt %d, from a stack of %lld%s): %s", hash, qty, attempt, (long long)f.qty,
          carried > 0 && !f.exact ? ", not the carried one" : "", tx_ok(tx) ? "accepted" : "refused");
}

static void do_add(uint64_t ped, uint32_t hash, int qty, int attempt) {
    static const uint32_t reasons[] = { REASON_ADD_ITEM, REASON_GIVE_LOADOUT, REASON_WEAPON_ADD };
    uint8_t flags[16] = { 1 };   /* byte 0 = notify, so the game shows the new item */
    uint64_t invs[3];
    uint32_t tx = 0;
    int n = collect_inventories(ped, invs), which = attempt % 3;
    if (g_state != 1) return;
    if (which >= n) { logf_("add %08x (attempt %d): no inventory number %d, skipped", hash, attempt, which); return; }
    if (!call_add(invs[which], &tx, hash, qty, reasons[(attempt / 3) % 3], flags)) { disable("inv_add_item_direct_slot faulted"); return; }
    logf_("add %08x x%d (attempt %d): %s", hash, qty, attempt, tx_ok(tx) ? "accepted" : "refused");
}

/* 0.58.10: how "carried" was decided the last time, and the game's own pocket balance. */
static void cash_why(void) {
    static const char *how[] = { "no count named any slots: the wallet slot f8248dc6 alone", "the scripts' larger count",
                                 "the scripts' other count", "the game's pocket balance",
                                 "the one wallet stack the game counts (fork change)" };
    logf_("cash: carried by %s (counts sent %lld / %lld, pocket pathset 96f2de61 $%lld)", how[g_cash_how >= 0 && g_cash_how <= 4 ? g_cash_how : 0],
          (long long)g_game_cash, (long long)g_game_cash2, (long long)g_cash_pocket);
}
static void do_query(uint64_t ped) {
    Cash cash[MAX_CASH];
    int64_t total = 0;
    int64_t held = 0;
    int n = find_cash(ped, cash, &total), c;
    if (g_state != 1) return;
    c = carried_cash(cash, n, &held);
    logf_("cash: $%lld in %d places; carried $%lld (the game counts %lld)", (long long)total, n, (long long)held, (long long)g_game_cash);
    for (int i = 0; i < n && i < 12; i++)    /* (a dozen lines at most) */
        logf_("cash %d: $%lld, slot %08x%s", i, (long long)cash[i].value, cash[i].slot, i < c ? " (carried)" : "");
    cash_why();
}

/* Takes `amount` out of one cash item. True when the game accepted it. */
static bool take_cash(const Cash *c, int64_t amount) {
    static const uint32_t reasons[] = { REASON_REMOVE_WEAPON, REASON_ADD_ITEM, REASON_GIVE_LOADOUT };
    __declspec(align(16)) uint8_t guid[16];
    memcpy(guid, c->guid, 16);
    for (int r = 0; r < 3; r++) {
        uint32_t tx = 0;
        int64_t now = c->value;
        if (!call_remove(c->inv, &tx, guid, amount, reasons[r])) { disable("taking cash faulted"); return false; }
        if (tx_ok(tx)) return true;
        if (rd(c->item + OFF_ITEM_QUANTITY, &now, 8) && now < c->value) return true;
    }
    return false;
}

/* 0.30.0 / 0.31.0, "INV K 7c407083 <dollars> <ped> 0" ("make it so cash set aside can be sent
 * to buckme" / "copy how menyoo does it called bank balance"). The cash item has accounts: each
 * stack sits under one of its keys (+0x40; Menyoo's "Pocket Cash", "Checking / Wallet", "Phone
 * Savings" and so on are these keys). 0.30.0 added fresh cash, which the game always puts in
 * the wallet. 0.31.0 MOVES the dollars from the wallet's stack into the bank's stack with the
 * game's own move (what _INVENTORY_MOVE_INVENTORY_ITEM does: request type 0x9D558BEDBAF47087,
 * reason joaat("Moved") 0xDFADCFB3, source guid +0x18, target guid +0x28, quantity +0x38,
 * target key +0x44, run by 0x2ED6280). No money is made: the scripts then refill the wallet
 * from what was put aside, and ask again. The bank is the account with the most room (Menyoo's
 * caps: ce548cf5 and 8cb0ee3f have none). Every move is checked: the wallet must lose the
 * dollars and the bank gain them. Key code 0xE8 says moved, 0x07 says not. */
#define SLOT_BUCKME 0x006854cfu
#define VK_BANK_OK  0xE8
#define VK_BANK_NO  0x07
#define RVA_FN_MOVE_ITEM 0x02ed6280ull
typedef void (*FnMoveItem)(uint64_t inv, uint32_t *tx, const uint8_t *request, uint8_t flag);
static volatile int g_bank_state;
/* 0.45.0 ("everything paid for on the app should be paid from buckme"): "INV Y 7c407083 <dollars>
 * <ped> 0" pays out of BuckMe (the cash stacks under 006854cf, then 81cc2559: the BuckMe group
 * 545aa73a), never the wallet. Key 0x0B: this plugin can; 0xE0: paid; 0xE5: not (too little). */
#define VK_BPAY_ALIVE 0x0B
#define VK_BPAY_OK    0xE0
#define VK_BPAY_NO    0xE5
static volatile int g_bpay_state;       /* 0 under way, 1 paid, 2 not */       /* 0 under way, 1 moved, 2 not */
static const struct { uint32_t key; int64_t cap; } k_cash_caps[] = {   /* Menyoo DX12 4.1.2's table */
    { 0x5a709045u, 5000 }, { 0x006854cfu, 15000 }, { 0x81cc2559u, 85000 }, { 0x9e5f7b71u, 400000 },
    { 0x33aff5cfu, 1500000 }, { 0x937a1270u, 5000 }, { 0x788d0627u, 95000 }, { 0xa4373f43u, 400000 },
    { 0x8d339a67u, 500000 }, { 0x3afc3978u, 1000000 }, { 0x5eb6df7cu, 10000 }, { 0xf8248dc6u, 20000 },
    { 0x294d4374u, 30000 }, { 0x45e7f673u, 45000 }, { 0x9db6ea77u, 50000 }, { 0x3f3827b5u, 100000 },
    { 0xdb7e8e1cu, 100000 }, { 0xbf05c3c8u, 450000 }, { 0x5ccc9f66u, 1500000 }, { 0x153116ceu, 4000000 },
    { 0x3cff7c31u, 5000000 }, { 0xce548cf5u, -1 }, { 0x8cb0ee3fu, -1 } };
static int64_t cash_room(const Cash *c) {
    for (int i = 0; i < (int)(sizeof k_cash_caps / sizeof k_cash_caps[0]); i++)
        if (k_cash_caps[i].key == c->slot) return k_cash_caps[i].cap < 0 ? INT64_MAX : k_cash_caps[i].cap - c->value;
    return -1;                          /* an account Menyoo does not list: not known */
}
static bool call_move(uint64_t inv, uint32_t *tx, const uint8_t *req) {
    __try { ((FnMoveItem)(g_base + RVA_FN_MOVE_ITEM))(inv, tx, req, 0); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}
/* 0.33.0 ("buckme still isnt working"): BuckMe is not one fixed account. The phone shows the
 * game's own balance of cash in pathset 0x54A4FBDB (the wallet is pathset 0x545AA73A; both read
 * with the game's routine at 0xB1EF00, as its phone-balance routine 0x5A820C0 does, names from
 * Menyoo's rvas.json). The accounts whose stacks add up to that balance are BuckMe's; the
 * dollars are moved into the one with the most room, and the move counts only if the game's
 * BuckMe balance grew by exactly that much. */
#define RVA_FN_CASH_BALANCE 0x00b1ef00ull
/* 0.39.0 ("it still says i have 300000"): the two were the wrong way round. The money the user
 * sees as BuckMe (HUD) is group 0x545AA73A (accounts 81cc2559 + 006854cf, $338,849 then); the
 * deposits of 0.36-0.38 went into 0x54A4FBDB (788d0627 + 937a1270), which the user does not see. */
#define PATHSET_WALLET      0x54a4fbdbu     /* the other group, logged only */
#define PATHSET_BUCKME      0x545aa73au
typedef int64_t (*FnCashBalance)(uint64_t inv, uint32_t item, uint32_t pathset);
static bool cash_balance(uint64_t inv, uint32_t pathset, int64_t *out) {
    __try { *out = ((FnCashBalance)(g_base + RVA_FN_CASH_BALANCE))(inv, HASH_CASH, pathset); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}
/* 0.35.0 ("buckme still isnt working": the log said BuckMe $100,000 = $95,000 + $5,000, both
 * accounts at the game's limit). The game keeps each cash account's limit on the cash item's
 * catalogue record (catalogue 0xABB75A0, lookup 0xB1ED80; record +0x40: entries of { limit,
 * account }, +0x48 how many; read by ITEMDATABASE::_ITEMDATABASE_GET_ITEM_MAX_COUNT_IN_SLOT
 * through 0x1729700). As Menyoo's "Phone Savings cap" does, the limit of the BuckMe account
 * the money goes to is raised to $25,000,000 (Menyoo's own ceiling), and the accounts so raised
 * are kept in scripts\.data\drug_bank_caps.txt and raised again at every game start, so a
 * balance above the old limit is never held to it. */
#define RVA_CATALOG_DB      0x0abb75a0ull
static bool data_path(wchar_t *out, const wchar_t *name);
static void file_put(const wchar_t *path, const char *text);
static bool file_get(const wchar_t *path, char *buf, DWORD size);
#define RVA_FN_CATALOG_ITEM 0x00b1ed80ull
#define BANK_CAP            25000000ll
typedef uint64_t (*FnCatalogItem)(uint64_t db, uint32_t hash);
static uint64_t cash_cap_entry(uint32_t key) {
    uint64_t db = rd64(g_base + RVA_CATALOG_DB), def = 0, arr;
    uint16_t n = 0;
    if (db < 0x10000) return 0;
    __try { def = ((FnCatalogItem)(g_base + RVA_FN_CATALOG_ITEM))(db, HASH_CASH); }
    __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
    if (def < 0x10000 || rd32(def + 8) != HASH_CASH || !rd(def + 0x48, &n, 2) || n == 0 || n > 256) return 0;
    arr = rd64(def + 0x40);
    if (arr < 0x10000) return 0;
    for (uint16_t i = 0; i < n; i++) if (rd32(arr + (uint64_t)i * 16 + 8) == key) return arr + (uint64_t)i * 16;
    return 0;
}
static int64_t cash_cap(uint32_t key) {
    uint64_t e = cash_cap_entry(key);
    int64_t cap = -1;
    if (e == 0 || !rd(e, &cap, 8)) return -1;
    return cap;
}
/* 0.40.0 ("it seems to add money straight into cash now i thought there was a limit" / "it works
 * into buckme though"): group 545aa73a holds BuckMe (006854cf) AND the account the game fills
 * with the cash that does not fit in the wallet (81cc2559). 0.39.0 lifted both limits, so a sale
 * over $20,000 went into cash whole. Only BuckMe's own limit is ever raised now; the others keep
 * the game's (put back at the next game start, as the raise lives in memory only). */
static bool cash_cap_raise(uint32_t key) {
    uint64_t e;
    int64_t cap = -1;
    if (key != SLOT_BUCKME) return false;
    e = cash_cap_entry(key);
    if (e == 0 || !rd(e, &cap, 8) || cap <= 0) return false;
    if (cap >= BANK_CAP) return true;
    __try { *(volatile int64_t *)e = BANK_CAP; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
    logf_("buckme: the game's limit for account %08x raised from $%lld to $%lld (as Menyoo's savings cap does)", key, (long long)cap, (long long)BANK_CAP);
    return true;
}
static void bank_caps_keep(uint32_t key) {
    wchar_t path[MAX_PATH * 2];
    char text[400], add[16];
    if (!data_path(path, L"drug_bank_caps.txt")) return;
    if (!file_get(path, text, sizeof text)) text[0] = 0;
    _snprintf_s(add, sizeof add, _TRUNCATE, "%08x", key);
    if (strstr(text, add)) return;
    if (strlen(text) + 10 >= sizeof text) return;
    strcat_s(text, sizeof text, add);
    strcat_s(text, sizeof text, "\n");
    file_put(path, text);
}
/* Every half minute or so: the kept accounts' limits raised again (a new game start, or the
 * game putting its own limits back). */
static void bank_caps_step(void) {
    wchar_t path[MAX_PATH * 2];
    char text[400], *p;
    if (g_state != 1 || g_tick % 1290 != 300) return;
    if (!data_path(path, L"drug_bank_caps.txt") || !file_get(path, text, sizeof text)) return;
    for (p = text; *p; ) {
        unsigned key = 0;
        if (sscanf_s(p, "%8x", &key) == 1 && key != 0) cash_cap_raise(key);
        while (*p && *p != '\n') p++;
        while (*p == '\n' || *p == '\r') p++;
    }
    if (strcmp(text, "006854cf\n") != 0) {       /* 0.40.0: the list keeps BuckMe alone */
        file_put(path, strstr(text, "006854cf") ? "006854cf\n" : "");
        logf_("buckme: the kept limits list now holds BuckMe (006854cf) alone");
    }
}

/* 0.36.0 ("buckme still isnt working i need to find a way to pay into buckme"): a deposit as
 * Menyoo's "add cash" to Phone Savings makes it. The game's own add routine (0x2EC47E0, the one
 * that gives drugs) asks the slot finder 0x8F8C70 where the item goes; its fifth argument, the
 * slot definition, is left empty there, so cash lands in its default (the wallet). Here the
 * same steps are taken with BuckMe's definition (0x3338D40 for pathset 0x54A4FBDB, Menyoo's
 * inv_lookup_slot_def): a batch (0x2EC2410), one add request per place the finder gives
 * (0x2EBA520, Menyoo's inv_add_req_ctor; added by 0x15A4F20, freed by 0xBFE920), sent by
 * 0xDAABA0. Then the game's BuckMe balance is read again, and as much as it grew is taken out
 * of the wallet: no money is made or lost. */
#define RVA_FN_SLOT_DEF     0x03338d40ull
#define RVA_FN_BATCH_NEW    0x02ec2410ull
#define RVA_FN_FIND_SLOTS   0x008f8c70ull
#define RVA_FN_ADD_REQ      0x02eba520ull
#define RVA_FN_BATCH_ADD    0x015a4f20ull
#define RVA_FN_REQ_FREE     0x00bfe920ull
#define RVA_FN_BATCH_SEND   0x00daaba0ull
#define RVA_FN_MEM_FREE     0x04d9c130ull
#define RVA_ADD_GUID        0x0abb6900ull
typedef uint64_t (*FnSlotDef)(uint32_t pathset);
typedef uint64_t (*FnBatchNew)(uint64_t inv, uint32_t reason, uint8_t notify, uint64_t zero);
typedef uint8_t  (*FnFindSlots)(uint64_t inv, uint32_t hash, int64_t qty, void *list, uint64_t def, const void *key);
typedef void *   (*FnAddReq)(void *req, uint32_t hash, int64_t qty, const void *place, uint32_t key, uint8_t b0,
                             uint32_t reason, const void *guid, uint64_t zero, uint8_t b1);
typedef void     (*FnBatchAdd)(uint64_t batch, void *req, uint8_t notify);
typedef void     (*FnReqFree)(void *req);
typedef void     (*FnBatchSend)(uint64_t inv, uint32_t *tx, uint64_t *batch);
typedef void     (*FnMemFree)(void *p);
typedef void     (*FnBatchDrop)(uint64_t batch, uint32_t how);
/* 0.37.0 ("it says buckme did not take it but after a reload i got the money in the account"):
 * the game takes the deposit (its tx accepted) but its BuckMe figure only catches up later, so
 * an accepted deposit is the payment: it is taken from the wallet at once, no move is tried
 * after it (that paid twice), and the phone's bank figures are published again (0x5A820C0,
 * Menyoo's publish_phone_bank_balances: reads wallet and BuckMe, hands both to the phone). */
#define RVA_FN_PHONE_BANK   0x05a820c0ull
typedef void (*FnPhoneBank)(uint64_t inv);
static void phone_bank_refresh(uint64_t inv) {
    __try { ((FnPhoneBank)(g_base + RVA_FN_PHONE_BANK))(inv); }
    __except (EXCEPTION_EXECUTE_HANDLER) { logf_("buckme: refreshing the phone's bank figures faulted"); }
}
/* 0.38.0 ("i cant see the money getting added live"): the game's BuckMe figure catches up a few
 * seconds after a deposit, but the phone was refreshed only at once, before that. Now the figure
 * is watched (every 15 ticks, for up to 2,400) and the phone refreshed each time it changes. */
static uint64_t g_bw_inv;
static int64_t g_bw_last, g_bw_goal;
static uint32_t g_bw_until;
static void bank_watch(uint64_t inv, int64_t now, int64_t goal) {
    g_bw_inv = inv; g_bw_last = now; g_bw_goal = goal; g_bw_until = g_tick + 2400;
}
static bool cash_balance(uint64_t inv, uint32_t pathset, int64_t *out);
static void bank_watch_step(void) {
    int64_t v = -1;
    if (g_bw_inv == 0 || g_tick % 15 != 7) return;
    if ((int32_t)(g_tick - g_bw_until) > 0) {
        logf_("buckme: the game's BuckMe figure stayed at $%lld (waited for $%lld)", (long long)g_bw_last, (long long)g_bw_goal);
        g_bw_inv = 0;
        return;
    }
    if (!cash_balance(g_bw_inv, PATHSET_BUCKME, &v) || v == g_bw_last) return;
    g_bw_last = v;
    phone_bank_refresh(g_bw_inv);
    logf_("buckme: the game's BuckMe figure is now $%lld: the phone refreshed", (long long)v);
    if (v >= g_bw_goal) g_bw_inv = 0;
}
typedef struct { uint32_t cap, count; uint8_t *items; __declspec(align(16)) uint8_t inline_[4 * 0x38]; } SlotList;
/* Returns the places the finder gave (-1 = BuckMe's definition not found, -2 = faulted). */
static int bank_add(uint64_t inv, int64_t qty, uint32_t *tx, char *how, size_t how_n) {
    __declspec(align(16)) static uint8_t req[0x200];
    __declspec(align(16)) uint8_t guid[16];
    SlotList list;
    uint64_t def, batch = 0;
    int placed = 0;
    size_t used = 0;
    how[0] = 0;
    __try {
        def = ((FnSlotDef)(g_base + RVA_FN_SLOT_DEF))(PATHSET_BUCKME);
        if (def == 0) return -1;
        memcpy(guid, (const void *)(g_base + RVA_ADD_GUID), 16);
        /* notify 1 ("it needs to refresh the hud so it shows the money"): as the game's own add does
         * for a sale's cash, so its HUD shows the change */
        batch = ((FnBatchNew)(g_base + RVA_FN_BATCH_NEW))(inv, REASON_ADD_ITEM, 1, 0);
        if (batch == 0) return 0;
        memset(&list, 0, sizeof list);
        list.cap = 4;
        list.items = list.inline_;
        if (((FnFindSlots)(g_base + RVA_FN_FIND_SLOTS))(inv, HASH_CASH, qty, &list, def, NULL) && list.count > 0) {
            for (uint32_t i = 0; i < list.count && i < 16; i++) {
                uint8_t *e = list.items + (size_t)i * 0x38;
                uint32_t key = *(uint32_t *)(e + 0x30);
                int64_t amount = *(int64_t *)(e + 0x20);
                if (used + 32 < how_n) used += _snprintf_s(how + used, how_n - used, _TRUNCATE, " %08x:$%lld", key, (long long)amount);
                if (key == 0 || *(uint64_t *)e == 0 || *(uint64_t *)(e + 8) == 0 || amount <= 0) continue;
                memset(req, 0, sizeof req);
                ((FnAddReq)(g_base + RVA_FN_ADD_REQ))(req, HASH_CASH, amount, e, key, 0, REASON_ADD_ITEM, guid, 0, 1);
                ((FnBatchAdd)(g_base + RVA_FN_BATCH_ADD))(batch, req, 1);
                ((FnReqFree)(g_base + RVA_FN_REQ_FREE))(req);
                placed++;
            }
        }
        if (list.items != list.inline_ && list.items != NULL) ((FnMemFree)(g_base + RVA_FN_MEM_FREE))(list.items);
        if (placed > 0 && rd32(batch + 0x16c) != 0) {
            ((FnBatchSend)(g_base + RVA_FN_BATCH_SEND))(inv, tx, &batch);
        } else {
            uint64_t vt = rd64(batch);
            if (vt > 0x10000) ((FnBatchDrop)rd64(vt + 0x18))(batch, 1);
            if (placed > 0) placed = 0;
        }
    }
    __except (EXCEPTION_EXECUTE_HANDLER) { return -2; }
    return placed;
}

/* 0.38.0 ("it just adds 20000 cash and removes it then adds it again"): direct = the dollars are
 * the mod's put-aside cash, not yet in the game. They go into BuckMe in one deposit, with no
 * wallet in between (the wallet holds $20,000, so it took a round per $20,000) and nothing taken
 * from the wallet; never by the move. */
static void do_bank(uint64_t ped, int qty, bool direct) {
    static Cash cash[MAX_CASH];
    __declspec(align(16)) uint8_t req[0x60];
    uint32_t keys[16];
    int64_t sums[16], total = 0, room = 0, bm0 = -1, bm1 = -1, wal = -1, w_now = 0, b_now = 0;
    int n, i, k, g = 0, w = -1, b = -1, look, mask, found = 0;
    uint32_t tx = 0;
    char list[400];
    size_t used = 0;
    n = find_cash(ped, cash, &total);
    if (g_state != 1) return;
    for (i = 0; i < n; i++) if (cash[i].slot == SLOT_CARRIED && (w < 0 || cash[i].value > cash[w].value)) w = i;
    if (w >= 0) {                   /* fork change: the wallet stack the game counts, not the largest */
        int64_t pocket = -1;
        if (!cash_balance(cash[w].inv, PATHSET_POCKET, &pocket)) pocket = -1;
        i = counted_stack(cash, n, pocket);
        if (i >= 0) w = i;
    }
    if (direct && w < 0) for (i = 0; i < n && w < 0; i++) if (cash[i].inv != 0) w = i;
    if (direct && w < 0) { logf_("buckme $%d from what was put aside: no cash account found: nothing paid", qty); g_bank_state = 2; return; }
    if (!direct && (w < 0 || cash[w].value < qty)) { logf_("buckme $%d: the wallet holds $%lld: nothing moved", qty, w < 0 ? 0ll : (long long)cash[w].value); g_bank_state = 2; return; }
    if (!cash_balance(cash[w].inv, PATHSET_BUCKME, &bm0) || !cash_balance(cash[w].inv, PATHSET_WALLET, &wal)) {
        logf_("buckme: asking the game for the BuckMe balance faulted: nothing moved"); g_bank_state = 2; return;
    }
    list[0] = 0;
    for (i = 0; i < n; i++) {                       /* the accounts other than the wallet, and what each holds */
        if (cash[i].slot == SLOT_CARRIED) continue;
        for (k = 0; k < g && keys[k] != cash[i].slot; k++) { }
        if (k == g) { if (g == 16) continue; keys[g] = cash[i].slot; sums[g] = 0; g++; }
        sums[k] += cash[i].value;
    }
    for (k = 0; k < g && used + 24 < sizeof list; k++) used += _snprintf_s(list + used, sizeof list - used, _TRUNCATE, " %08x=$%lld", keys[k], (long long)sums[k]);
    logf_("buckme $%d: the game says BuckMe $%lld, the other group (54a4fbdb) $%lld; accounts:%s", qty, (long long)bm0, (long long)wal, list[0] ? list : " none");
    /* 0.36.0: BuckMe's accounts get room first (all of them), then the deposit, Menyoo's way. */
    if (bm0 > 0) {
        int fm = 0;
        for (mask = 1; mask < (1 << (g < 12 ? g : 12)) && !fm; mask++) {
            int64_t sum = 0;
            for (k = 0; k < g && k < 12; k++) if (mask & (1 << k)) sum += sums[k];
            if (sum == bm0) fm = mask;
        }
        for (k = 0; k < g && k < 12; k++) if ((fm & (1 << k)) && cash_cap_raise(keys[k])) bank_caps_keep(keys[k]);
    }
    {
        char how[300];
        int64_t grown;
        int placed;
        uint64_t inv = cash[w].inv;
        for (i = 0; i < n; i++) if (cash[i].slot != SLOT_CARRIED && cash[i].inv != 0) { inv = cash[i].inv; break; }
        tx = 0;
        placed = bank_add(inv, qty, &tx, how, sizeof how);
        if (placed == -2) { disable("adding cash to BuckMe faulted"); g_bank_state = 2; return; }
        if (placed > 0 && !cash_balance(cash[w].inv, PATHSET_BUCKME, &bm1)) bm1 = -1;
        grown = placed > 0 && bm1 > bm0 ? bm1 - bm0 : 0;
        if (grown > qty) grown = qty;
        if (grown <= 0 && placed > 0 && tx_ok(tx)) grown = qty;      /* accepted: the figure follows later */
        if (grown > 0) {
            bool took = direct ? true : take_cash(&cash[w], grown);
            bank_watch(cash[w].inv, bm1 > bm0 ? bm1 : bm0, bm0 + grown);
            if (direct) {
                phone_bank_refresh(cash[w].inv);
                logf_("buckme $%d: paid into BuckMe straight from what was put aside (tx %08x accepted, places:%s): BuckMe $%lld before",
                      qty, tx, how, (long long)bm0);
                g_bank_state = 1;
                return;
            }
            phone_bank_refresh(cash[w].inv);
            if (!cash_balance(cash[w].inv, PATHSET_BUCKME, &bm1)) bm1 = -1;
            if (took) {
                logf_("buckme $%d: paid into BuckMe (Menyoo's way, tx %08x accepted, places:%s): BuckMe $%lld -> $%lld now (the rest shows when the game catches up), $%lld taken from the wallet",
                      qty, tx, how, (long long)bm0, (long long)bm1, (long long)grown);
            } else {
                logf_("buckme $%d: BuckMe took $%lld but taking it from the wallet failed", qty, (long long)grown);
            }
            g_bank_state = 1;
            return;
        }
        logf_("buckme $%d: Menyoo's way gave nothing (%s, places:%s, tx %08x%s, BuckMe still $%lld); trying the move",
              qty, placed == -1 ? "no BuckMe slot definition" : placed == 0 ? "the game found no place for it" : "sent",
              how[0] ? how : " none", tx, tx_ok(tx) ? " accepted" : " refused", (long long)bm1);
        bm1 = -1;
        if (direct) { g_bank_state = 2; return; }
    }
    if (bm0 <= 0) { logf_("buckme: BuckMe holds $0, so there is no BuckMe account to move into: nothing moved"); g_bank_state = 2; return; }
    for (mask = 1; mask < (1 << (g < 12 ? g : 12)) && !found; mask++) {     /* the fewest accounts that make the balance */
        int64_t sum = 0;
        for (k = 0; k < g && k < 12; k++) if (mask & (1 << k)) sum += sums[k];
        if (sum == bm0) found = mask;
    }
    if (!found) { logf_("buckme: no set of accounts adds up to the BuckMe balance: nothing moved"); g_bank_state = 2; return; }
    for (i = 0; i < n; i++) {                       /* the biggest stack of BuckMe's accounts */
        if (cash[i].slot == SLOT_CARRIED) continue;
        for (k = 0; k < g && keys[k] != cash[i].slot; k++) { }
        if (k >= 12 || !(found & (1 << k))) continue;
        if (b < 0 || cash[i].value > cash[b].value) b = i;
    }
    if (b >= 0) {
        int64_t cap = cash_cap(cash[b].slot);
        if (cap > 0 && cap - cash[b].value < qty && cash_cap_raise(cash[b].slot)) {
            bank_caps_keep(cash[b].slot);
            cap = cash_cap(cash[b].slot);
        }
        room = cap > 0 ? cap - cash[b].value : cash_room(&cash[b]);
        if (room < 0) room = qty;                   /* the limit is not known: tried */
    }
    if (b < 0 || room < qty) {
        logf_("buckme $%d: BuckMe is full (room for $%lld in account %08x): nothing moved", qty, (long long)room, b < 0 ? 0u : cash[b].slot);
        g_bank_state = 2;
        return;
    }
    memset(req, 0, sizeof req);
    *(uint32_t *)(req + 0x10) = 0xdfadcfb3u;        /* joaat("Moved") */
    req[0x14] = 1;
    memcpy(req + 0x18, cash[w].guid, 16);
    memcpy(req + 0x28, cash[b].guid, 16);
    *(int64_t *)(req + 0x38) = qty;
    *(uint32_t *)(req + 0x44) = cash[b].slot;
    if (!call_move(cash[w].inv, &tx, req)) { disable("moving cash faulted"); g_bank_state = 2; return; }
    for (look = 0; look < 30; look++) {             /* the game may finish it a frame later */
        if (cash_balance(cash[w].inv, PATHSET_BUCKME, &bm1) && bm1 != bm0) break;
        Sleep(50);
    }
    rd(cash[w].item + OFF_ITEM_QUANTITY, &w_now, 8);
    rd(cash[b].item + OFF_ITEM_QUANTITY, &b_now, 8);
    if (bm1 == bm0 + qty) {
        logf_("buckme $%d: moved from the wallet into BuckMe (account %08x): BuckMe $%lld -> $%lld", qty, cash[b].slot, (long long)bm0, (long long)bm1);
        g_bank_state = 1;
        return;
    }
    logf_("buckme $%d: the game's move (tx %08x%s) left BuckMe at $%lld (was $%lld), the wallet stack $%lld, the account stack $%lld", qty, tx,
          tx_ok(tx) ? ", accepted" : ", refused", (long long)bm1, (long long)bm0, (long long)w_now, (long long)b_now);
    g_bank_state = 2;
}

/* A purchase: the items go in first (and come out again if the cash cannot be taken). */
static void do_buy(uint64_t ped, uint32_t hash, int qty, int price) {
    uint8_t flags[16] = { 1 };
    Cash cash[MAX_CASH];
    uint64_t invs[3];
    int64_t total = 0, remaining = price;
    uint32_t tx = 0;
    int n = find_cash(ped, cash, &total), count, variant;
    if (g_state != 1) return;
    /* Only the cash carried pays: it is the money the game shows. The ped's other cash
     * balances (seen in the game: two more, with other slot numbers) are left alone, or a
     * player whose money reads $0 could go on buying. find_cash puts the carried cash first. */
    n = carried_cash(cash, n, &total);
    if (total < price) {
        logf_("buy %08x x%d for $%d: refused, only $%lld carried", hash, qty, price, (long long)total);
        do_query(ped);          /* 0.58.10: every cash stack and how "carried" was decided, for the log */
        return;
    }
    count = collect_inventories(ped, invs);
    if (g_state != 1 || count < 1) return;
    /* A refused request changes nothing, so the variants can be tried one after the other. */
    for (variant = 0; variant < 9; variant++) {
        static const uint32_t reasons[] = { REASON_ADD_ITEM, REASON_GIVE_LOADOUT, REASON_WEAPON_ADD };
        if (variant % 3 >= count) continue;
        tx = 0;
        if (!call_add(invs[variant % 3], &tx, hash, qty, reasons[variant / 3], flags)) { disable("inv_add_item_direct_slot faulted"); return; }
        if (tx_ok(tx)) break;
    }
    if (variant >= 9) {
        logf_("buy %08x x%d for $%d: the game refused the item (no stash bag, or no room), nothing charged", hash, qty, price);
        return;
    }
    for (int i = 0; i < n && remaining > 0; i++) {
        int64_t take = cash[i].value < remaining ? cash[i].value : remaining;
        if (take <= 0) continue;
        if (take_cash(&cash[i], take)) remaining -= take;
        else if (g_state != 1) return;
    }
    if (price > 0 && remaining == price) {
        __declspec(align(16)) uint8_t guid[16];
        Found f;
        find_item(ped, hash, 0, &f);
        if (g_state == 1 && f.found) {
            memcpy(guid, f.guid, 16);
            tx = 0;
            if (!call_remove(f.inv, &tx, guid, qty, REASON_REMOVE_WEAPON)) { disable("inv_remove_item_by_guid faulted"); return; }
        }
        logf_("buy %08x x%d for $%d: the cash could not be taken, item taken back", hash, qty, price);
        return;
    }
    logf_("buy %08x x%d: charged $%lld of $%d ($%lld carried before, item variant %d)%s", hash, qty,
          (long long)(price - remaining), price, (long long)total, variant,
          g_cash_how == 4 ? ", from the wallet stack the game counts (fork change)" : "");
}

/* 0.17.9: a payment, from the cash carried only (as do_buy), all or nothing. */
static void do_pay(uint64_t ped, int price) {
    Cash cash[MAX_CASH];
    int64_t total = 0, remaining = price;
    int n = find_cash(ped, cash, &total);
    if (g_state != 1) return;
    n = carried_cash(cash, n, &total);
    if (total < price) {
        logf_("pay $%d: refused, only $%lld carried", price, (long long)total);
        do_query(ped);          /* 0.58.10 */
        return;
    }
    for (int i = 0; i < n && remaining > 0; i++) {
        int64_t take = cash[i].value < remaining ? cash[i].value : remaining;
        if (take <= 0) continue;
        if (take_cash(&cash[i], take)) remaining -= take;
        else if (g_state != 1) return;
    }
    logf_("pay $%d: charged $%lld ($%lld carried before)%s", price, (long long)(price - remaining), (long long)total,
          g_cash_how == 4 ? ", from the wallet stack the game counts (fork change)" : "");
}

/* 0.51.1 (a player: "cant buy traphouses despite having the money in buckme"): the accounts the
 * game counts as BuckMe, as it lists them for a deposit (the same find as bank_add's). A player's
 * BuckMe of $64,865 was three accounts (9e5f7b71 $61,552, 81cc2559 $3,062, 33aff5cf $251), and a
 * payment looked at two fixed ones only. */
static int bm_group(uint64_t inv, uint32_t *keys, int max) {
    SlotList list;
    uint64_t def;
    int g = 0;
    __try {
        def = ((FnSlotDef)(g_base + RVA_FN_SLOT_DEF))(PATHSET_BUCKME);
        if (def == 0) return 0;
        memset(&list, 0, sizeof list);
        list.cap = 4;
        list.items = list.inline_;
        if (((FnFindSlots)(g_base + RVA_FN_FIND_SLOTS))(inv, HASH_CASH, 1, &list, def, NULL) && list.count > 0) {
            for (uint32_t i = 0; i < list.count && i < 16 && g < max; i++) {
                uint32_t key = *(uint32_t *)(list.items + (size_t)i * 0x38 + 0x30);
                int k;
                if (key == 0 || key == SLOT_CARRIED) continue;
                for (k = 0; k < g && keys[k] != key; k++) { }
                if (k == g) keys[g++] = key;
            }
        }
        if (list.items != list.inline_ && list.items != NULL) ((FnMemFree)(g_base + RVA_FN_MEM_FREE))(list.items);
    }
    __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
    return g;
}

/* 0.45.0: a payment out of BuckMe. Only the BuckMe accounts are touched; a part payment the game
 * refused halfway is put back into BuckMe, so it is all or nothing. 0.51.1: every account of the
 * BuckMe group pays (the two old ones first), not only 006854cf and 81cc2559. */
static void do_bpay(uint64_t ped, int price) {
    static Cash cash[MAX_CASH];
    uint32_t keys[18] = { SLOT_BUCKME, 0x81cc2559u };
    int64_t total = 0, have = 0, remaining = price, bm0 = -1, bm1 = -1;
    uint64_t inv = 0;
    int n = find_cash(ped, cash, &total), i, k, nk = 2, extra;
    uint32_t more[16];
    if (g_state != 1) return;
    for (i = 0; i < n && inv == 0; i++) if (cash[i].slot == keys[0] || cash[i].slot == keys[1]) inv = cash[i].inv;
    for (i = 0; i < n && inv == 0; i++) if (cash[i].inv != 0) inv = cash[i].inv;
    extra = inv ? bm_group(inv, more, 16) : 0;
    for (i = 0; i < extra; i++) {
        for (k = 0; k < nk && keys[k] != more[i]; k++) { }
        if (k == nk && nk < 18) keys[nk++] = more[i];
    }
    for (i = 0; i < n; i++) {
        if (cash[i].slot == SLOT_CARRIED) continue;
        for (k = 0; k < nk && keys[k] != cash[i].slot; k++) { }
        if (k < nk) have += cash[i].value;
    }
    if (inv == 0 || have < price) {
        logf_("buckme pay $%d: refused, BuckMe holds $%lld (%d accounts)", price, (long long)have, nk);
        g_bpay_state = 2;
        return;
    }
    if (!cash_balance(inv, PATHSET_BUCKME, &bm0)) bm0 = -1;
    for (k = 0; k < nk && remaining > 0; k++) {
        for (i = 0; i < n && remaining > 0; i++) {
            int64_t take;
            if (cash[i].slot != keys[k]) continue;
            take = cash[i].value < remaining ? cash[i].value : remaining;
            if (take <= 0) continue;
            if (take_cash(&cash[i], take)) remaining -= take;
            else if (g_state != 1) { g_bpay_state = 2; return; }
        }
    }
    if (remaining > 0) {
        uint32_t tx = 0;
        char how[200];
        if (remaining < price) bank_add(inv, price - remaining, &tx, how, sizeof how);
        logf_("buckme pay $%d: the game took only $%lld: put back, nothing paid", price, (long long)(price - remaining));
        g_bpay_state = 2;
        return;
    }
    phone_bank_refresh(inv);
    if (!cash_balance(inv, PATHSET_BUCKME, &bm1)) bm1 = -1;
    if (bm0 >= 0) bank_watch(inv, bm1 >= 0 ? bm1 : bm0, bm0 - price);
    logf_("buckme pay $%d: paid from %d accounts (BuckMe $%lld before, $%lld now)", price, nk, (long long)bm0, (long long)bm1);
    g_bpay_state = 1;
}

/* ---- Files in bin\scripts\.data ---- */
static bool data_path(wchar_t *out, const wchar_t *name) {
    wchar_t *slash;
    if (wcscpy_s(out, MAX_PATH * 2, g_log_path) != 0) return false;
    slash = wcsrchr(out, L'\\');
    if (!slash) return false;
    slash[1] = 0;
    return wcscat_s(out, MAX_PATH * 2, L"scripts\\.data\\") == 0 && wcscat_s(out, MAX_PATH * 2, name) == 0;
}

/* Replaces a small text file and makes sure it is on disk before returning. */
static void file_put(const wchar_t *path, const char *text) {
    DWORD done = 0;
    HANDLE h = CreateFileW(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return;
    WriteFile(h, text, (DWORD)strlen(text), &done, NULL);
    FlushFileBuffers(h);
    CloseHandle(h);
}

/* 0.58.1 (players: the game stutters near gang blocks): the two "being done" notes were written
 * with file_put, and its flush to the disk took 3 ms a time here: twelve of them for every ped
 * made, 37 ms a ped, a second and a half of standing game for a block's forty men. A note is
 * there for the case that the GAME closes; what a closed handle holds Windows writes out by
 * itself then, so the notes go without the flush (0.16 ms). Only the PC itself going down
 * within seconds could lose one. What is learnt (the .skip and .off files) is flushed as before. */
static void file_put_soon(const wchar_t *path, const char *text) {
    DWORD done = 0;
    HANDLE h = CreateFileW(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return;
    WriteFile(h, text, (DWORD)strlen(text), &done, NULL);
    CloseHandle(h);
}

static bool file_get(const wchar_t *path, char *buf, DWORD size) {
    DWORD got = 0;
    HANDLE h = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return false;
    if (!ReadFile(h, buf, size - 1, &got, NULL)) got = 0;
    CloseHandle(h);
    buf[got] = 0;
    return true;
}

/* ---- Every item of the ped's inventories, written to a file ---- */
static void dump_table(FILE *f, uint32_t groups, uint64_t table, int *count) {
    uint8_t grp[0x190], raw[0x70];
    if (groups == 0 || groups > 4096 || table <= 0x10000) return;
    for (uint32_t g = 0; g < groups; g++) {
        if (!rd(table + (uint64_t)g * 0x190, grp, sizeof grp)) break;
        for (int s = 0; s < 16; s++) {
            const uint8_t *slot = grp + 0x10 + s * 0x18;
            uint64_t item_ptr, def;
            if (grp[s] & 0x80) continue;
            memcpy(&item_ptr, slot + 0x10, 8);
            if (item_ptr <= 0x10000 || !rd(item_ptr, raw, sizeof raw)) continue;
            def = rd64(item_ptr + OFF_ITEM_DEF);
            fprintf(f, "item %016llx hash %08x qty %lld slot %08x guid ", (unsigned long long)item_ptr,
                    def > 0x10000 ? rd32(def + OFF_DEF_HASH) : 0, (long long)rd64(item_ptr + OFF_ITEM_QUANTITY),
                    rd32(item_ptr + OFF_ITEM_SLOT));
            for (int b = 0; b < 16; b++) fprintf(f, "%02x", slot[b]);
            fprintf(f, "\n  raw");
            for (int b = 0; b < (int)sizeof raw; b++) fprintf(f, "%s%02x", b % 8 == 0 ? " " : "", raw[b]);
            fprintf(f, "\n");
            (*count)++;
        }
    }
}

static void do_dump(uint64_t ped) {
    wchar_t path[MAX_PATH * 2];
    uint64_t invs[3];
    FILE *f = NULL;
    int n = collect_inventories(ped, invs), count = 0;
    if (g_state != 1 || !data_path(path, L"drug_inv_dump.txt") || _wfopen_s(&f, path, L"w") != 0 || !f) return;
    fprintf(f, "ped %016llx, entity id %x, %d inventories\n", (unsigned long long)ped, rd32(ped + OFF_PED_ENTITY_ID), n);
    for (int i = 0; i < n; i++) {
        uint64_t inner = rd64(invs[i] + 0x10);
        fprintf(f, "inventory %d at %016llx, inner %016llx\n", i, (unsigned long long)invs[i], (unsigned long long)inner);
        if (inner > 0x10000) dump_table(f, rd32(inner + 0x60), rd64(inner + 0x68), &count);
        fprintf(f, "inventory %d, own table\n", i);
        dump_table(f, rd32(invs[i] + 0x10), rd64(invs[i] + 0x18), &count);
    }
    fclose(f);
    logf_("dump: %d items written to scripts\\.data\\drug_inv_dump.txt", count);
}

/* ---- The Plug's ped ---- */
typedef struct { uint32_t outfit_hash, metaped_key, flags; } OutfitHandle;
typedef struct { uint64_t *args; void *ret; int32_t flag; uint32_t pad; uint64_t more[12]; } NativeCtx;

/* Steps that can be left out if one of them ever closes the game; OFF = no peds at all. */
#define SKIP_VARIATION  1
#define SKIP_OUTFIT     2
#define SKIP_ALPHA      4
#define SKIP_PROOF      8
#define SKIP_TASKS      16
#define SKIP_MISSION    32
#define SKIP_CUST_OFF   64      /* no customers; the Plug stays */
#define SKIP_OFF        128

/* One ped this plugin made: the Plug, or the customer waiting at a drop-off. */
typedef struct {
    uint64_t handle[2];         /* his script handle (first, so it is 16-byte aligned) */
    uint64_t ent;               /* his entity, 0 = none */
    uint64_t model;             /* model hash asked for */
    uint32_t ent_id, model_id, token;
    float    pos[3], heading;
    int      wait;              /* ticks left for the model to load, 0 = not waiting */
    int      age;               /* ticks since he was created */
    int      failures, vanished;
    bool     blocked, told, customer;
    bool     asked_old;         /* the fallback request has been tried for this model */
    bool     riding;            /* the customer was told to get into a car */
    uint64_t car[2];            /* that car's script handle */
    int      seat;
    bool     ride_warp;         /* 0.34.0: a two-door car: put in the seat once he is at the car */
    bool     ride_put;          /* 0.34.0: he was put in the seat */
    int      ride_phase;        /* 0.47.1: 1 walking round to his door, 2 getting in */
    ULONGLONG ride_since;       /* 0.47.1: when he set off for the door */
    const char *who;
    uint32_t gun;               /* 0.13.3: the weapon he was armed with, 0 = none */
    int      gun_looks;         /* looks since, while it is watched */
    bool     gun_seen;          /* the game showed it in his hand */
    int      gun_how;           /* 0.17.2: the last way it was drawn (see foe_draw) */
    /* 0.23.2: arming him, step by step (foe_arm, foe_stock) */
    uint32_t arm_sets[6];       /* the weapon sets to try, in order */
    int      arm_n, arm_at;     /* how many, and how many were given */
    int      arm_looks;         /* looks since the last step */
    int      arm_added;         /* plain inventory adds tried */
    bool     arm_has;           /* the game says the gun is his (HAS_PED_GOT_WEAPON) */
    /* 0.19.0: a bodyguard, or a crew member who fights for you */
    bool     body_set;          /* he was put in your group */
    bool     body_member;       /* the game says he is in it (if not, he is told to follow you) */
    bool     body_fight;        /* he was sent at somebody */
    int      press_looks;       /* 0.54.0: looks since he was told to hold you up */
    int      react_health;      /* 0.21.0: his health at the last look */
    bool     sided;             /* 0.21.3: a crew member was put on your side (the game's relationship group) */
    bool     body_car;          /* he was told to get into your car */
    uint64_t body_foe[2];       /* whom he was sent at */
    int      body_looks;        /* seconds since he was set up */
    int      body_far;          /* seconds you have sat in a vehicle without him */
    int      body_follow;       /* seconds since he was last told to follow */
    /* 0.20.0: a crew member's idle clip */
    int      act;               /* which looped clip he stands in (1 to 3), 0 = none */
    int      act_state;         /* 0 not started, 1 the loop plays, 2 a gesture plays */
    int      act_next;          /* seconds until the next gesture, or until the gesture is over */
    /* 0.25.0: a job in his zone ("they walk around and do their normal duties") */
    int      role;              /* 0 stands (idle clip), 1 walks about the zone */
    float    home[4];           /* the zone's middle and how far he may walk (home[3]) */
    bool     roaming;           /* he was told to walk about */
    int      buddy;             /* 0.55.0: job 6: the place (1-MAX_RIVAL) of the man he walks beside */
    uint32_t busy_until;        /* 0.56.0: a deal's clips play on him until this tick: his idle clip waits */
    bool     buffed;            /* 0.26.0: a gang's shot caller was given his health and armour */
    int      kit;               /* 0.27.0: a corner man's upgrades: 1 trained shooter, 2 armour */
    int      ride;              /* 0.28.0, a drive-by rider: 0 waits for the car, 1 gets in, 2 fights from it */
    uint32_t ride_t;            /* when he was told to get in */
    bool guard_armed;           /* 0.52.0: a guard (rival role 5) was given his rifle while calm */
} Slot;

/* A customer who was sent off: he walks away and is removed a while later. One who sat in a
 * car gets out first; `out` counts the ticks since he was told to, 0 = he was on foot. */
typedef struct { uint64_t handle[2]; uint64_t ent; uint32_t ent_id; int age, out; } Leaving;
#define OUT_FIRST_LOOK  60      /* ticks before asking whether he is out of the car */
#define OUT_GIVE_UP     650     /* about 15 seconds: he is told to walk off anyway */
#define MAX_LEAVING    48      /* 0.55.0: it was 8; a block's men walk off, they are not taken away on the spot */
#define LEAVING_TICKS  5200     /* about two minutes */
#define LEAVING_FAR    110.0f   /* 0.58.5: metres from you: one who was sent off is taken away there, not after the two minutes */
#define LEAVING_LOOK   90       /* 0.58.5: ticks between two looks at how far one of them is */

__declspec(align(16)) static Slot g_plug = { .who = "plug ped" };
/* 0.42.0: the Cook (drug_cook.luau), who sells cooking supplies from the back of his van. Made,
 * guarded and kept the way the Plug is: "drug_dealer: COOK S ...", "COOK C ...", "COOK T ...",
 * "COOK D". While one of his lines is handled g_for_cook is set: the car and the prompt's
 * words are then his. */
__declspec(align(16)) static Slot g_cookman = { .who = "cook ped" };
static bool g_for_cook;
/* 0.44.0: hired workers (drug_cook.luau and drug_grow.luau; see handle_work). */
/* 0.46.0: six (slots 4 to 6 are a grow room's growers, one for 5 pots). */
#define MAX_WORK 6
__declspec(align(16)) static Slot g_work0 = { .who = "worker 1" };
__declspec(align(16)) static Slot g_work1 = { .who = "worker 2" };
__declspec(align(16)) static Slot g_work2 = { .who = "worker 3" };
__declspec(align(16)) static Slot g_work3 = { .who = "worker 4" };
__declspec(align(16)) static Slot g_work4 = { .who = "worker 5" };
__declspec(align(16)) static Slot g_work5 = { .who = "worker 6" };
static Slot *const g_work[MAX_WORK] = { &g_work0, &g_work1, &g_work2, &g_work3, &g_work4, &g_work5 };
static void work_tick(void);
/* 0.47.0 ("make it l2 and triangle on a worker to collect what they have been working on"): while
 * drug_cook.luau asks key 0xEE (every tick you are near your workers), locking on to a worker shows
 * the game's prompt "Collect" on him; a press is answered once by key 0xF0 + his slot (0 to 5). */
#define VK_WORK_ALIVE  0xEE
#define VK_WORK_HIT    0xF0
static ULONGLONG g_work_until, g_work_fired[MAX_WORK];
static int       g_work_slot = -1;
__declspec(align(16)) static Slot g_cust = { .who = "customer", .customer = true };
/* 0.12.0: the rival dealers of a trap. Made, guarded and removed the way customers are. */
#define MAX_FOES 3
__declspec(align(16)) static Slot g_foe0 = { .who = "gangster 1", .customer = true };
__declspec(align(16)) static Slot g_foe1 = { .who = "gangster 2", .customer = true };
__declspec(align(16)) static Slot g_foe2 = { .who = "gangster 3", .customer = true };
static Slot *const g_foe[MAX_FOES] = { &g_foe0, &g_foe1, &g_foe2 };
/* 0.17.0 ("make it so that you can schedule orders for a certain time and take multiple orders
 * at once", all of them waiting at once): the customers of the other orders you took stand at
 * their own drop-offs, made, guarded and removed the way the customer is.
 *     drug_dealer: CUST Q <n, 1 to 4> <x> <y> <z> <heading in degrees> <model hash, 16 hex>
 *     drug_dealer: CUST E <n>      he walks off
 *     drug_dealer: CUST X          all of them walk off
 * Q puts waiting customer n there (asked again, he is kept). "CUST S" at a spot where one of
 * them stands makes him the customer of the order under way (no new ped); "CUST Q" at the spot
 * of that customer makes him a waiting one again (the order was put back for later). Key code
 * 0x88 is "down" while this works (and customers can be made). */
#define MAX_WAIT 4
__declspec(align(16)) static Slot g_wait0 = { .who = "waiting customer 1", .customer = true };
__declspec(align(16)) static Slot g_wait1 = { .who = "waiting customer 2", .customer = true };
__declspec(align(16)) static Slot g_wait2 = { .who = "waiting customer 3", .customer = true };
__declspec(align(16)) static Slot g_wait3 = { .who = "waiting customer 4", .customer = true };
static Slot *const g_wait[MAX_WAIT] = { &g_wait0, &g_wait1, &g_wait2, &g_wait3 };
#define VK_WAIT_ALIVE   0x88
/* 0.18.0 ("hire multiple corners of gangsters to sell for you", step 2: the crew you see): the
 * people of your corners (drug_plug.luau), made, guarded and removed the way customers are.
 * They stand on a corner while you are near it; nothing else is done with them yet.
 *     drug_dealer: CUST K <n, 1 to 6> <x> <y> <z> <heading in degrees> <model hash, 16 hex>
 *     drug_dealer: CUST L <n>      he walks off
 *     drug_dealer: CUST M          all of them walk off
 * K puts crew member n there (asked again, he is kept; asked for somewhere else, the old one
 * walks off and a new one is made). */
/* 0.48.0 ("I WANT TO OVERHAUL THE GANG SYSTEM", "MORE LIKE SAN ANDREAS"): places 25 to 30 are your
 * gang's men hanging out in a territory of yours (lib\drug_turf.luau); the corners keep 1 to 24. */
#define MAX_CORNER 30       /* 0.20.0: three corners, five people each (was 6); 0.27.0: eight each */
__declspec(align(16)) static Slot g_corner0 = { .who = "corner crew 1", .customer = true };
__declspec(align(16)) static Slot g_corner1 = { .who = "corner crew 2", .customer = true };
__declspec(align(16)) static Slot g_corner2 = { .who = "corner crew 3", .customer = true };
__declspec(align(16)) static Slot g_corner3 = { .who = "corner crew 4", .customer = true };
__declspec(align(16)) static Slot g_corner4 = { .who = "corner crew 5", .customer = true };
__declspec(align(16)) static Slot g_corner5 = { .who = "corner crew 6", .customer = true };
__declspec(align(16)) static Slot g_corner6 = { .who = "corner crew 7", .customer = true };
__declspec(align(16)) static Slot g_corner7 = { .who = "corner crew 8", .customer = true };
__declspec(align(16)) static Slot g_corner8 = { .who = "corner crew 9", .customer = true };
__declspec(align(16)) static Slot g_corner9 = { .who = "corner crew 10", .customer = true };
__declspec(align(16)) static Slot g_corner10 = { .who = "corner crew 11", .customer = true };
__declspec(align(16)) static Slot g_corner11 = { .who = "corner crew 12", .customer = true };
__declspec(align(16)) static Slot g_corner12 = { .who = "corner crew 13", .customer = true };
__declspec(align(16)) static Slot g_corner13 = { .who = "corner crew 14", .customer = true };
__declspec(align(16)) static Slot g_corner14 = { .who = "corner crew 15", .customer = true };
__declspec(align(16)) static Slot g_corner15 = { .who = "corner crew 16", .customer = true };
__declspec(align(16)) static Slot g_corner16 = { .who = "corner crew 17", .customer = true };
__declspec(align(16)) static Slot g_corner17 = { .who = "corner crew 18", .customer = true };
__declspec(align(16)) static Slot g_corner18 = { .who = "corner crew 19", .customer = true };
__declspec(align(16)) static Slot g_corner19 = { .who = "corner crew 20", .customer = true };
__declspec(align(16)) static Slot g_corner20 = { .who = "corner crew 21", .customer = true };
__declspec(align(16)) static Slot g_corner21 = { .who = "corner crew 22", .customer = true };
__declspec(align(16)) static Slot g_corner22 = { .who = "corner crew 23", .customer = true };
__declspec(align(16)) static Slot g_corner23 = { .who = "corner crew 24", .customer = true };
__declspec(align(16)) static Slot g_corner24 = { .who = "homie 1", .customer = true };
__declspec(align(16)) static Slot g_corner25 = { .who = "homie 2", .customer = true };
__declspec(align(16)) static Slot g_corner26 = { .who = "homie 3", .customer = true };
__declspec(align(16)) static Slot g_corner27 = { .who = "homie 4", .customer = true };
__declspec(align(16)) static Slot g_corner28 = { .who = "homie 5", .customer = true };
__declspec(align(16)) static Slot g_corner29 = { .who = "homie 6", .customer = true };
static Slot *const g_corner[MAX_CORNER] = { &g_corner0, &g_corner1, &g_corner2, &g_corner3, &g_corner4, &g_corner5, &g_corner6,
    &g_corner7, &g_corner8, &g_corner9, &g_corner10, &g_corner11, &g_corner12, &g_corner13, &g_corner14, &g_corner15,
    &g_corner16, &g_corner17, &g_corner18, &g_corner19, &g_corner20, &g_corner21, &g_corner22, &g_corner23,
    &g_corner24, &g_corner25, &g_corner26, &g_corner27, &g_corner28, &g_corner29 };

/* 0.22.0: the crew of a rival corner (see rival_step); 0.25.0: up to twelve, a gang's zone;
 * 0.26.0: 24 (the zone's twelve, its backup, and its shot caller in place 24). */
/* 0.55.0 (set 192, "i want each gang zone to be filled with gang members ... many of them"): 44
 * places (it was 24): 1-20 and 25-44 a block's men, 21-24 a plug's guards as before. */
#define MAX_RIVAL 44
__declspec(align(16)) static Slot g_rival0 = { .who = "rival 1", .customer = true };
__declspec(align(16)) static Slot g_rival1 = { .who = "rival 2", .customer = true };
__declspec(align(16)) static Slot g_rival2 = { .who = "rival 3", .customer = true };
__declspec(align(16)) static Slot g_rival3 = { .who = "rival 4", .customer = true };
__declspec(align(16)) static Slot g_rival4 = { .who = "rival 5", .customer = true };
__declspec(align(16)) static Slot g_rival5 = { .who = "rival 6", .customer = true };
__declspec(align(16)) static Slot g_rival6 = { .who = "rival 7", .customer = true };
__declspec(align(16)) static Slot g_rival7 = { .who = "rival 8", .customer = true };
__declspec(align(16)) static Slot g_rival8 = { .who = "rival 9", .customer = true };
__declspec(align(16)) static Slot g_rival9 = { .who = "rival 10", .customer = true };
__declspec(align(16)) static Slot g_rival10 = { .who = "rival 11", .customer = true };
__declspec(align(16)) static Slot g_rival11 = { .who = "rival 12", .customer = true };
__declspec(align(16)) static Slot g_rival12 = { .who = "rival 13", .customer = true };
__declspec(align(16)) static Slot g_rival13 = { .who = "rival 14", .customer = true };
__declspec(align(16)) static Slot g_rival14 = { .who = "rival 15", .customer = true };
__declspec(align(16)) static Slot g_rival15 = { .who = "rival 16", .customer = true };
__declspec(align(16)) static Slot g_rival16 = { .who = "rival 17", .customer = true };
__declspec(align(16)) static Slot g_rival17 = { .who = "rival 18", .customer = true };
__declspec(align(16)) static Slot g_rival18 = { .who = "rival 19", .customer = true };
__declspec(align(16)) static Slot g_rival19 = { .who = "rival 20", .customer = true };
__declspec(align(16)) static Slot g_rival20 = { .who = "rival 21", .customer = true };
__declspec(align(16)) static Slot g_rival21 = { .who = "rival 22", .customer = true };
__declspec(align(16)) static Slot g_rival22 = { .who = "rival 23", .customer = true };
__declspec(align(16)) static Slot g_rival23 = { .who = "rival 24", .customer = true };
__declspec(align(16)) static Slot g_rival24 = { .who = "rival 25", .customer = true };
__declspec(align(16)) static Slot g_rival25 = { .who = "rival 26", .customer = true };
__declspec(align(16)) static Slot g_rival26 = { .who = "rival 27", .customer = true };
__declspec(align(16)) static Slot g_rival27 = { .who = "rival 28", .customer = true };
__declspec(align(16)) static Slot g_rival28 = { .who = "rival 29", .customer = true };
__declspec(align(16)) static Slot g_rival29 = { .who = "rival 30", .customer = true };
__declspec(align(16)) static Slot g_rival30 = { .who = "rival 31", .customer = true };
__declspec(align(16)) static Slot g_rival31 = { .who = "rival 32", .customer = true };
__declspec(align(16)) static Slot g_rival32 = { .who = "rival 33", .customer = true };
__declspec(align(16)) static Slot g_rival33 = { .who = "rival 34", .customer = true };
__declspec(align(16)) static Slot g_rival34 = { .who = "rival 35", .customer = true };
__declspec(align(16)) static Slot g_rival35 = { .who = "rival 36", .customer = true };
__declspec(align(16)) static Slot g_rival36 = { .who = "rival 37", .customer = true };
__declspec(align(16)) static Slot g_rival37 = { .who = "rival 38", .customer = true };
__declspec(align(16)) static Slot g_rival38 = { .who = "rival 39", .customer = true };
__declspec(align(16)) static Slot g_rival39 = { .who = "rival 40", .customer = true };
__declspec(align(16)) static Slot g_rival40 = { .who = "rival 41", .customer = true };
__declspec(align(16)) static Slot g_rival41 = { .who = "rival 42", .customer = true };
__declspec(align(16)) static Slot g_rival42 = { .who = "rival 43", .customer = true };
__declspec(align(16)) static Slot g_rival43 = { .who = "rival 44", .customer = true };
static Slot *const g_rival[MAX_RIVAL] = { &g_rival0, &g_rival1, &g_rival2, &g_rival3, &g_rival4, &g_rival5, &g_rival6,
    &g_rival7, &g_rival8, &g_rival9, &g_rival10, &g_rival11, &g_rival12, &g_rival13, &g_rival14, &g_rival15, &g_rival16,
    &g_rival17, &g_rival18, &g_rival19, &g_rival20, &g_rival21, &g_rival22, &g_rival23,
    &g_rival24, &g_rival25, &g_rival26, &g_rival27, &g_rival28, &g_rival29, &g_rival30, &g_rival31, &g_rival32, &g_rival33,
    &g_rival34, &g_rival35, &g_rival36, &g_rival37, &g_rival38, &g_rival39, &g_rival40, &g_rival41, &g_rival42, &g_rival43 };
/* 0.56.0 (set 193): the people of a deal you can watch: buyers, and street sellers (see buy_step) */
#define MAX_BUY 6
__declspec(align(16)) static Slot g_buy0 = { .who = "buyer 1", .customer = true };
__declspec(align(16)) static Slot g_buy1 = { .who = "buyer 2", .customer = true };
__declspec(align(16)) static Slot g_buy2 = { .who = "buyer 3", .customer = true };
__declspec(align(16)) static Slot g_buy3 = { .who = "buyer 4", .customer = true };
__declspec(align(16)) static Slot g_buy4 = { .who = "buyer 5", .customer = true };
__declspec(align(16)) static Slot g_buy5 = { .who = "buyer 6", .customer = true };
static Slot *const g_buy[MAX_BUY] = { &g_buy0, &g_buy1, &g_buy2, &g_buy3, &g_buy4, &g_buy5 };
static bool g_rival_hot;                /* they are fighting you */
static bool g_rival_clear;              /* all of them are dead */
static bool g_rival_done[MAX_RIVAL];    /* you have been at his body */
static bool g_rival_dead[MAX_RIVAL];    /* he was seen dead (the game may take the body away) */
static bool g_rival_spared[MAX_RIVAL];  /* 0.58.6: he is dead or knocked out and it was not you or yours: not counted, nobody fights for it */
/* 0.23.0: the dealer a tip led you to (see dealer_step). */
__declspec(align(16)) static Slot g_dealer = { .who = "dealer", .customer = true };
static int g_dl_state;                  /* 0 he stands there, 1 he fights you, 2 robbed or looted */
static int g_dl_aim, g_dl_body;         /* looks in a row with a gun on him; looks with you at his body */
static bool g_dl_scared;                /* 0.32.0: the game has called him intimidated (said once) */
static bool g_dl_brave, g_dl_set_up, g_dl_dead, g_dl_guarded;
/* 0.29.0 ("more menacing ... actual gang members who are hostile if you talk to them"): two
 * armed men of his gang stand with him. Lock on to talk to any of them, put a gun on one, or
 * hurt one, and all of them open fire. */
#define MAX_DLG 2
__declspec(align(16)) static Slot g_dlg0 = { .who = "dealer's man 1", .customer = true };
__declspec(align(16)) static Slot g_dlg1 = { .who = "dealer's man 2", .customer = true };
static Slot *const g_dlg[MAX_DLG] = { &g_dlg0, &g_dlg1 };
static bool g_dl_hot;                   /* his men fight you */
static bool g_dl_over;                  /* the scripts are done with him ("CUST F"); his men who fight stay */
static bool g_dlg_set[MAX_DLG], g_dlg_on[MAX_DLG], g_dlg_dead[MAX_DLG];
/* 0.58.0 ("you should be able to rob the dealer ... so he doesnt just shoot straight up there
 * should be a high chance he surrenders"): a dealer who is not a brave one gives it up, and so
 * do his men: with a gun on any of them they put theirs away and their hands go up. */
static bool g_dl_yield;                 /* his men have stood down */
static int  g_dl_held;                  /* looks in a row with a gun on him while the game does not call him intimidated */
static bool g_dl_up, g_dl_gave;         /* the plugin put his hands up; the plugin's own hand-over runs */
static bool g_dl_own_fight;             /* said once: the game's own reactions have him fighting */

/* ---- 0.21.0: who stands on your corners ("i want the gangsters to be african american",
 * "keep mexicans aswell"). Nothing in the game's data says what a character looks like, so
 * you choose by eye: the crew menu's "Swap him out" ("CUST R") sends the man you are locked on
 * to away for good and puts somebody else in his place. A look is a ped model and one of that
 * model's outfits (a metaped outfit is the whole person: head, build, clothes). The man in
 * each place is remembered and comes back as he was; a look swapped out is never picked
 * again. Kept in scripts\.data\drug_crew_looks.txt:
 *     S <place 1-15> <model, 16 hex> <outfit, 8 hex>      who stands there
 *     B <model, 16 hex> <outfit, 8 hex>                   never again
 * Delete the file to start over. */
#define MAX_BANS 200
static struct { uint64_t model; uint32_t outfit; } g_look[MAX_CORNER], g_ban[MAX_BANS];
static int      g_bans;
static uint64_t g_pool[32];             /* the models the scripts name ("CUST N", and each "CUST K") */
static int      g_pool_n;
static bool     g_looks_read, g_looks_dirty;
static wchar_t  g_looks_path[MAX_PATH * 2];

static int corner_index(const Slot *s) {
    int i;
    for (i = 0; i < MAX_CORNER; i++) if (g_corner[i] == s) return i;
    return -1;
}

static bool look_banned(uint64_t model, uint32_t outfit) {
    int i;
    for (i = 0; i < g_bans; i++) if (g_ban[i].model == model && g_ban[i].outfit == outfit) return true;
    return false;
}

/* 0.21.1: in the game each of these models came out in ONE outfit every time ("swapped out"
 * e536.../03f91c38 came straight back in another place, 35bf.../ccf1c3ed in the same one). So
 * a model with a look that was swapped out is not picked at all, and the man who takes a
 * place is somebody of the scripts' whole list ("CUST N"), nobody the other places have
 * if that can be had. */
static uint32_t risk_rand(void);
static bool you_handle(uint64_t *h2);
static void handle_wear(const char *m);     /* 0.50.0 */
static bool model_banned(uint64_t model) {
    int i;
    for (i = 0; i < g_bans; i++) if (g_ban[i].model == model) return true;
    return false;
}
static void pool_add(uint64_t model) {
    int i;
    if (model == 0) return;
    for (i = 0; i < g_pool_n; i++) if (g_pool[i] == model) return;
    if (g_pool_n < 32) g_pool[g_pool_n++] = model;
}
static uint64_t look_other(uint64_t not_this, int place) {
    uint64_t fresh[32], any[32];
    int nf = 0, na = 0, i, k;
    for (i = 0; i < g_pool_n; i++) {
        bool used = false;
        if (g_pool[i] == not_this || model_banned(g_pool[i])) continue;
        any[na++] = g_pool[i];
        for (k = 0; k < MAX_CORNER; k++) if (k != place && g_look[k].model == g_pool[i]) used = true;
        if (!used) fresh[nf++] = g_pool[i];
    }
    if (nf > 0) return fresh[risk_rand() % (uint32_t)nf];
    return na > 0 ? any[risk_rand() % (uint32_t)na] : 0;
}

static void looks_read(void) {
    static char text[16000];
    char *line, *next = NULL;
    if (g_looks_read) return;
    g_looks_read = true;
    if (!data_path(g_looks_path, L"drug_crew_looks.txt")) { g_looks_path[0] = 0; return; }
    if (!file_get(g_looks_path, text, sizeof text)) return;
    for (line = strtok_s(text, "\r\n", &next); line != NULL; line = strtok_s(NULL, "\r\n", &next)) {
        unsigned long long model = 0;
        unsigned int outfit = 0;
        int place = 0;
        if (sscanf_s(line, "S %d %llx %x", &place, &model, &outfit) == 3 && place >= 1 && place <= MAX_CORNER) {
            g_look[place - 1].model = model;
            g_look[place - 1].outfit = outfit;
        } else if (sscanf_s(line, "B %llx %x", &model, &outfit) == 2 && g_bans < MAX_BANS && model != 0) {
            g_ban[g_bans].model = model;
            g_ban[g_bans].outfit = outfit;
            g_bans++;
        }
    }
    logf_("crew looks: %d swapped out for good (drug_crew_looks.txt)", g_bans);
}

static void looks_save(void) {
    static char text[16000];
    int n = 0, i, k;
    g_looks_dirty = false;
    if (g_looks_path[0] == 0) return;
    text[0] = 0;
    for (i = 0; i < MAX_CORNER; i++) {
        if (g_look[i].model == 0) continue;
        k = _snprintf_s(text + n, sizeof text - n, _TRUNCATE, "S %d %016llx %08x\r\n", i + 1, (unsigned long long)g_look[i].model, g_look[i].outfit);
        if (k < 0) break;
        n += k;
    }
    for (i = 0; i < g_bans; i++) {
        k = _snprintf_s(text + n, sizeof text - n, _TRUNCATE, "B %016llx %08x\r\n", (unsigned long long)g_ban[i].model, g_ban[i].outfit);
        if (k < 0) break;
        n += k;
    }
    file_put(g_looks_path, text);
}
static bool cust_off(void);
static Leaving  g_leaving[MAX_LEAVING];
static bool     g_leave_quiet;          /* 0.58.5: a whole crew is sent off: one line for all of them, not forty in one tick */
static int      g_guard;                /* ticks until the "being created" note is removed */
static bool     g_guard_cust;           /* that note is about a customer */
static int      g_skip, g_strikes, g_cust_strikes;
/* 0.53.4 (players: gang members in underwear, the Plug gone): one close of the game during a
 * step used to leave that step out for good (no outfits ever again), and one during the Plug's
 * making switched the Plug, the Cook and the workers off. A game that is closed or crashes
 * for its own reasons does that sooner or later. Now a step is only left out after
 * GUARD_STRIKES closes in a row during it, with no ped made cleanly in between; and what an
 * older plugin left out is tried again once. */
#define GUARD_STRIKES 3
#define GUARD_FORMAT  2
static int      g_step_strikes[6];      /* by the SKIP_ bit of the step: variation, outfit, alpha, proof, tasks, mission */
static wchar_t  g_note_path[MAX_PATH * 2], g_skip_path[MAX_PATH * 2], g_pedlog_path[MAX_PATH * 2];
static int      g_hold;                 /* ticks the customer still stands for a hand-over */
static bool     g_walk_due;             /* he was sent off meanwhile: he goes when they are over */
static int      g_restill;              /* ticks until the Plug is told to stand still again */

/* A line for vise.log; with `keep` also for the peds' own log file, which outlives the
 * session. The Plug's events are kept, a customer's only when something went wrong. */
static void pedlog(const Slot *s, bool keep, const char *fmt, ...) {
    char text[300], line[380];
    SYSTEMTIME t;
    DWORD done = 0;
    HANDLE h;
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(text, sizeof text, fmt, ap);
    va_end(ap);
    text[sizeof text - 1] = 0;
    logf_("%s: %s", s->who, text);
    if (!keep || g_pedlog_path[0] == 0) return;
    h = CreateFileW(g_pedlog_path, FILE_APPEND_DATA, FILE_SHARE_READ, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return;
    GetLocalTime(&t);
    _snprintf_s(line, sizeof line, _TRUNCATE, "%04d-%02d-%02d %02d:%02d:%02d  %s: %s\r\n", t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, s->who, text);
    WriteFile(h, line, (DWORD)strlen(line), &done, NULL);
    CloseHandle(h);
}

/* The note on disk says which step is running, and for which ped. It exists only while
 * engine routines run and for a few seconds after a ped is created; a normal exit never
 * leaves it behind. */
/* 0.58.5 (the user, on 0.58.1: "theres still lag spikes when entering territories"): measured in
 * the game, a gang's man took 3 ms to make, and 2 ms of it was this note: twelve times a man the
 * file was created, written and closed (and a virus scanner looks at every file that is closed
 * after a write, which on a player's PC costs far more than here). The note is now written
 * through one handle, kept from a ped's first step until the note is taken away. What is on
 * disk at any moment is what it was before: the step and whose, there while a ped is being
 * made and for the seconds after, gone otherwise; a game that closes mid-step leaves it. */
static HANDLE g_note_h = INVALID_HANDLE_VALUE;
static int    g_note_len;
static void note_close(void) {
    if (g_note_h != INVALID_HANDLE_VALUE) { CloseHandle(g_note_h); g_note_h = INVALID_HANDLE_VALUE; }
    g_note_len = 0;
}
static void note_stage(const Slot *s, int stage) {
    char text[24];
    DWORD done = 0;
    int len;
    double t_ = ms_now();
    _snprintf_s(text, sizeof text, _TRUNCATE, "%2d %d", stage, s->customer ? 1 : 0);    /* two places for the step: every note is as long as the last */
    len = (int)strlen(text);
    if (g_note_h == INVALID_HANDLE_VALUE) {
        g_note_h = CreateFileW(g_note_path, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_DELETE, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
        g_note_len = 0;
    }
    if (g_note_h != INVALID_HANDLE_VALUE) {
        if (SetFilePointer(g_note_h, 0, NULL, FILE_BEGIN) == INVALID_SET_FILE_POINTER || !WriteFile(g_note_h, text, (DWORD)len, &done, NULL)
            || (len < g_note_len && !SetEndOfFile(g_note_h))) {
            note_close();
            file_put_soon(g_note_path, text);       /* the handle would not take it: the 0.58.1 way, this once */
        } else g_note_len = len;
    }
    g_note_ms += ms_now() - t_;
}
static void note_remove(void) { note_close(); DeleteFileW(g_note_path); g_guard = 0; }

static void skip_save(void) {
    char text[120];
    _snprintf_s(text, sizeof text, _TRUNCATE, "%d %d %d %d %d %d %d %d %d %d", g_skip, g_strikes, g_cust_strikes, GUARD_FORMAT,
                g_step_strikes[0], g_step_strikes[1], g_step_strikes[2], g_step_strikes[3], g_step_strikes[4], g_step_strikes[5]);
    file_put(g_skip_path, text);
}

static const char *stage_name(int stage) {
    switch (stage) {
    case 0: return "asking the game for his model";
    case 1: return "setting up how he is created";
    case 2: return "creating him";
    case 3: return "picking his look";
    case 4: return "putting him in the world";
    case 5: return "choosing his outfit";
    case 6: return "dressing him";
    case 7: return "making him visible";
    case 8: return "making him unkillable";
    case 9: return "the first seconds after he was created";
    case 10: return "telling him to stand still";
    case 11: return "telling the game to keep him";
    default: return "an unknown step";
    }
}

/* At start: what was learnt before, and whether the game closed mid-step last time. */
static void guard_read(const wchar_t *note, const wchar_t *skip, const wchar_t *log);
static void note_check(void) {
    if (!data_path(g_note_path, L"drug_plug_ped.creating") || !data_path(g_skip_path, L"drug_plug_ped.skip")
        || !data_path(g_pedlog_path, L"drug_plug_ped.log")) {
        g_plug.blocked = g_cookman.blocked = g_cust.blocked = true;
        for (int w = 0; w < MAX_WORK; w++) g_work[w]->blocked = true;
        g_pedlog_path[0] = 0;
        return;
    }
    guard_read(NULL, NULL, NULL);
}

/* The rule itself. (With paths: the test's own files instead of the real ones.) */
static void guard_read(const wchar_t *note, const wchar_t *skip, const wchar_t *log) {
    char text[120];
    int stage = -1, who = 0, format = 0, bit = -1;
    const Slot *s;
    note_close();                               /* 0.58.5 */
    if (note) {
        wcscpy_s(g_note_path, MAX_PATH * 2, note);
        wcscpy_s(g_skip_path, MAX_PATH * 2, skip);
        wcscpy_s(g_pedlog_path, MAX_PATH * 2, log);
    }
    memset(g_step_strikes, 0, sizeof g_step_strikes);
    if (file_get(g_skip_path, text, sizeof text)) {
        sscanf_s(text, "%d %d %d %d %d %d %d %d %d %d", &g_skip, &g_strikes, &g_cust_strikes, &format,
                 &g_step_strikes[0], &g_step_strikes[1], &g_step_strikes[2], &g_step_strikes[3], &g_step_strikes[4], &g_step_strikes[5]);
        if (format != GUARD_FORMAT) {           /* 0.53.4: written under the old rule (one close was enough) */
            int old = g_skip & ~SKIP_CUST_OFF;
            memset(g_step_strikes, 0, sizeof g_step_strikes);
            g_skip &= SKIP_CUST_OFF;
            g_strikes = 0;
            skip_save();
            if (old) pedlog(&g_plug, true, "an older plugin had left steps out (%d): they are tried again (0.53.4)", old);
        }
    }
    if (file_get(g_note_path, text, sizeof text)) {
        DeleteFileW(g_note_path);
        if (sscanf_s(text, "%d %d", &stage, &who) < 1) stage = 9;
        s = who ? &g_cust : &g_plug;
        switch (stage) {
        case 3: bit = 0; break;             /* SKIP_VARIATION */
        case 5: case 6: bit = 1; break;     /* SKIP_OUTFIT */
        case 7: bit = 2; break;             /* SKIP_ALPHA */
        case 8: bit = 3; break;             /* SKIP_PROOF */
        case 10: bit = 4; break;            /* SKIP_TASKS */
        case 11: bit = 5; break;            /* SKIP_MISSION */
        case 1: case 2: case 4:
            /* The making itself. For the Plug that is the end of it. A customer gets a second
             * go: the one time this happened (2026-12-08) the game had just been teleported and
             * was still loading the place, and drug_dropoff.luau now waits that out. Twice in a
             * row, with no customer made in between, and customers are switched off. */
            /* 0.50.2 (the user: the crash guard should stop switching customers off for good):
             * a customer is only counted, never switched off. */
            /* 0.53.4: the Plug too is only switched off after GUARD_STRIKES closes in a row. */
            if (who) g_cust_strikes++;
            else if (++g_strikes >= GUARD_STRIKES) g_skip |= SKIP_OFF;
            break;
        case 0: case 9:
            if (who) g_cust_strikes++;              /* 0.50.2: no longer left out, nor switched off */
            else if (++g_strikes >= GUARD_STRIKES) g_skip |= SKIP_OFF;   /* 0.53.4: was 2, and he was left out for a session after one */
            break;
        default: if (who) g_cust_strikes++; else if (++g_strikes >= GUARD_STRIKES) g_skip |= SKIP_OFF; break;   /* 0.50.2, 0.53.4 */
        }
        if (bit >= 0 && ++g_step_strikes[bit] >= GUARD_STRIKES) g_skip |= 1 << bit;
        skip_save();
        pedlog(s, true, "last session the game closed during step %d (%s); %s", stage, stage_name(stage),
               bit >= 0 ? ((g_skip & (1 << bit)) ? "three times in a row: that step is left out from now on" : "counted, the step stays on (0.53.4)")
               : who ? "customers stay on (0.50.2)"
               : (g_skip & SKIP_OFF) ? "three times in a row: switched off now"
               : "counted, he stays on (0.53.4)");
    }
    /* 0.50.2: customers switched off by an older plugin come back, and the Plug's guard no
     * longer takes them with it. */
    if (g_skip & SKIP_CUST_OFF) {
        g_skip &= ~SKIP_CUST_OFF;
        skip_save();
        pedlog(&g_cust, true, "customers were switched off by an older plugin: on again (0.50.2)");
    }
    if (g_skip & SKIP_OFF) {
        g_plug.blocked = g_cookman.blocked = true;           /* 0.50.2: customers stay on */
        for (int w = 0; w < MAX_WORK; w++) g_work[w]->blocked = true;
        pedlog(&g_plug, true, "the Plug, the Cook and workers switched off; customers stay on (delete scripts\\.data\\drug_plug_ped.skip to try again)");
    } else {
        if (g_skip & SKIP_CUST_OFF) {
            g_cust.blocked = true;
            pedlog(&g_cust, true, "customers switched off (delete scripts\\.data\\drug_plug_ped.skip to try again)");
        }
        if (g_skip & ~SKIP_CUST_OFF) pedlog(&g_plug, true, "steps left out: %d", g_skip);
    }
}

/* True while `ent` is still the ped that was created (same pool slot, same entity id). */
static bool ped_live(uint64_t ent, uint32_t ent_id) {
    uint64_t pool = rd64(g_base + RVA_PED_POOL), storage, flags_ptr, off, idx;
    uint32_t elem, max, mask, fl = 0;
    if (ent <= 0x10000 || pool <= 0x10000 || ent_id == 0) return false;
    storage = rd64(pool + 0x00);
    elem = rd32(pool + 0x08);
    max = rd32(pool + 0x0c);
    flags_ptr = rd64(pool + 0x28);
    if (storage <= 0x10000 || flags_ptr <= 0x10000 || elem < 64 || elem > 32768 || max == 0 || max > 32768 || ent < storage) return false;
    off = ent - storage;
    if (off % elem != 0) return false;
    idx = off / elem;
    if (idx >= max || !rd(flags_ptr + idx * 4, &fl, 4)) return false;
    mask = rd32(pool + 0x30);
    if (mask != 0 ? (fl & mask) != mask : fl == 0) return false;
    return rd64(ent) > 0x10000 && rd32(ent + OFF_PED_ENTITY_ID) == ent_id;
}

typedef void      (*FnModelId)(uint64_t hash64, uint32_t *out_id, uint32_t flag);
typedef uint32_t *(*FnRequestModel)(uint32_t *token, uint32_t model_id);
typedef void      (*FnRequestPlain)(uint32_t *token, const uint32_t *model_id, const void *asker, const uint32_t *zero,
                                    uint8_t nine, uint8_t one, uint8_t none, const void *zero16);
typedef uint8_t   (*FnModelLoaded)(const uint32_t *token);
typedef void      (*FnReleaseModel)(uint32_t *token);
typedef uint8_t  *(*FnPedParams)(uint8_t *params, const uint32_t *model_id, const float *mat44);
typedef uint64_t  (*FnCreatePed)(uint8_t *params);
typedef void      (*FnRandomVariation)(uint64_t ped, uint32_t a, uint32_t b);
typedef void      (*FnAddToWorld)(uint64_t ped, uint32_t a, uint32_t b, uint32_t c, uint64_t d, uint8_t e);
typedef uint64_t  (*FnMetapedData)(uint32_t ent_id);
typedef OutfitHandle *(*FnPickOutfit)(OutfitHandle *out, uint32_t model_id, const uint8_t *filter);
typedef void      (*FnApplyOutfit)(uint32_t *token4, uint64_t ped, uint8_t mode, const OutfitHandle *outfit, uint8_t detail, const uint64_t *zero4);
typedef void      (*FnEntity)(uint64_t ent);
typedef uint64_t  (*FnDamageComp)(uint64_t ent);
typedef void      (*FnDamageFlag)(uint64_t comp, uint32_t flag, uint8_t on);
typedef void      (*FnDestroy)(uint64_t ent, uint8_t flag);
typedef void      (*FnScriptHandle)(uint64_t ent, uint64_t *out2, uint32_t mode);
typedef void      (*FnNative)(NativeCtx *ctx);

/* Runs one of the game's script commands: eight argument slots (a handle takes two). */
static bool native_run(uint64_t rva, uint64_t *args, void *ret) {
    __declspec(align(16)) uint64_t dummy[4] = { 0 };
    NativeCtx ctx;
    memset(&ctx, 0, sizeof ctx);
    ctx.args = args;
    ctx.ret = ret ? ret : (void *)dummy;
    __try { ((FnNative)(g_base + rva))(&ctx); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}

/* On a ped, by his handle: the handle, then up to two numbers. */
static bool handle_native(const uint64_t *handle, uint64_t rva, uint64_t a, uint64_t b, void *ret) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    args[0] = handle[0];
    args[1] = handle[1];
    args[2] = a;
    args[3] = b;
    return native_run(rva, args, ret);
}

static bool ped_native(const Slot *s, uint64_t rva, uint64_t a, uint64_t b, void *ret) {
    return handle_native(s->handle, rva, a, b, ret);
}

static uint32_t float_bits(float f) {
    uint32_t bits;
    memcpy(&bits, &f, 4);
    return bits;
}

static void slot_release_model(Slot *s) {
    if ((s->token & 0x3FFF) == 0) { s->token = 0; return; }
    __try { ((FnReleaseModel)(g_base + RVA_FN_RELEASE_MODEL))(&s->token); }
    __except (EXCEPTION_EXECUTE_HANDLER) { disable("releasing the ped model faulted"); }
    s->token = 0;
}

/* A routine of the game faulted while making this ped. The plugin stays up (items and cash
 * still work); only this kind of ped is left alone for the rest of the session. A fault on
 * the Plug stops customers too: they are made the same way. */
static void slot_fault(Slot *s, const char *what) {
    uint64_t at = g_fault_at;
    bool in_game = at >= g_base && at - g_base < BUILD_IMAGE_SIZE;
    s->wait = 0;
    s->blocked = s->told = true;
    if (!s->customer) g_cust.blocked = g_cust.told = true;
    pedlog(s, true, "%s faulted (code %08x at %s%llx): %s for the rest of this session", what, g_fault_code,
           in_game ? "game+" : "", (unsigned long long)(in_game ? at - g_base : at),
           s->customer ? "no customer peds" : "no peds");
}

static int slot_max_failures(const Slot *s) { return s->customer ? 6 : 3; }
static int slot_max_vanished(const Slot *s) { return s->customer ? 8 : 4; }

static void slot_failed(Slot *s, const char *why) {
    s->wait = 0;
    s->failures++;
    slot_release_model(s);
    note_remove();
    pedlog(s, true, "%s%s", why, s->failures >= slot_max_failures(s) ? " (no more tries this session)" : "");
}

/* Takes a ped this plugin made out of the world, if he is still the same ped. */
static void ped_destroy(uint64_t ped, uint32_t ent_id) {
    if (!ped_live(ped, ent_id)) return;
    __try {
        ((FnEntity)(g_base + RVA_FN_CLEAR_TASKS))(ped);
        ((FnDestroy)(g_base + RVA_FN_DESTROY_ENTITY))(ped, 0);
    } __except (EXCEPTION_EXECUTE_HANDLER) { disable("removing a ped faulted"); }
}

/* The model is loaded: create him, dress him, make him stay. The Plug is also unkillable. */
#define RVA_NAT_REL_GROUP       0x04bda5d0ull   /* (also below) 0.47.6: a worker on your side as he is made */
#define RVA_NAT_REL_GROUP_OF    0x04bcd6a0ull
static void slot_create(Slot *s) {
    static const uint32_t proof[] = { 0, 1, 2, 3, 4, 6 };
    s->roaming = s->buffed = false;     /* 0.25.0: a new man is told his job afresh */
    __declspec(align(16)) float mat[16];
    __declspec(align(16)) uint8_t params[0x180];
    __declspec(align(16)) uint64_t zero[4] = { 0, 0, 0, 0 };
    OutfitHandle outfit = { 0, 0, 0 };
    uint32_t token[4] = { 0, 0, 0, 0 }, model_id = s->model_id, ent_id = 0, one = 1, seven = 7, six = 6;
    uint64_t ped = 0, info, comp;
    float rad = s->heading * 0.01745329252f, sn = sinf(rad), cs = cosf(rad);
    volatile int stage = 0;
    bool tasks_ok = false;
    double t0 = ms_now(), ta = 0, lap[8] = { 0, 0, 0, 0, 0, 0, 0, 0 };   /* 0.58.2 */
    int picks = 0;

    g_note_ms = 0;
    memset(mat, 0, sizeof mat);
    memset(params, 0, sizeof params);
    mat[0] = cs;  mat[1] = sn;                     /* right   */
    mat[4] = -sn; mat[5] = cs;                     /* forward */
    mat[10] = 1.0f;                                /* up      */
    mat[12] = s->pos[0]; mat[13] = s->pos[1]; mat[14] = s->pos[2] + 0.05f;
    s->wait = 0;
    s->handle[0] = s->handle[1] = 0;
    g_guard_cust = s->customer;
    __try {
        note_stage(s, stage = 1);
        ta = ms_now();
        ((FnPedParams)(g_base + RVA_FN_PED_PARAMS))(params, &model_id, mat);
        lap[0] = ms_now() - ta;
        memcpy(params + 0x00, &one, 2);
        memcpy(params + 0x04, &seven, 4);
        memcpy(params + 0x08, &six, 2);
        params[0x60] = 0;
        params[0x64] = 1;
        params[0x69] = 1;
        note_stage(s, stage = 2);
        ta = ms_now();
        ped = ((FnCreatePed)(g_base + RVA_FN_CREATE_PED))(params);
        lap[1] = ms_now() - ta;
        if (ped > 0x10000) {
            if (!(g_skip & SKIP_VARIATION)) {
                note_stage(s, stage = 3);
                ta = ms_now();
                ((FnRandomVariation)(g_base + RVA_FN_RANDOM_VARIATION))(ped, 0, 0);
                lap[2] = ms_now() - ta;
            }
            note_stage(s, stage = 4);
            ta = ms_now();
            ((FnAddToWorld)(g_base + RVA_FN_ADD_TO_WORLD))(ped, 0, 0, 0, 0, 0);
            lap[3] = ms_now() - ta;
            ent_id = rd32(ped + OFF_PED_ENTITY_ID);
            if (!(g_skip & SKIP_OUTFIT)) {
                note_stage(s, stage = 5);
                ta = ms_now();
                if (ent_id != 0 && ((FnMetapedData)(g_base + RVA_FN_METAPED_DATA))(ent_id) > 0x10000) {
                    info = rd64(ped + OFF_ENTITY_MODEL);
                    if (info > 0x10000) {
                        int ci = corner_index(s), tries = 0;
                        uint32_t want = ci >= 0 && g_look[ci].model == s->model ? g_look[ci].outfit : 0;
                        /* 0.21.0: a corner's man gets the outfit he had (the game's own pick, asked
                         * until it comes up), and never one that was swapped out. */
                        do {
                            outfit.outfit_hash = outfit.metaped_key = outfit.flags = 0;
                            ((FnPickOutfit)(g_base + RVA_FN_PICK_OUTFIT))(&outfit, rd32(info + OFF_MODEL_ID), NULL);
                            picks++;
                            if (ci < 0 || outfit.outfit_hash == 0) break;
                            if (want != 0 ? outfit.outfit_hash == want : !look_banned(s->model, outfit.outfit_hash)) break;
                            if (want != 0 && tries == 79) want = 0;         /* it does not come up: anybody not swapped out */
                        } while (++tries < 120);
                        if (ci >= 0 && (g_look[ci].model != s->model || g_look[ci].outfit != outfit.outfit_hash)) {
                            g_look[ci].model = s->model;
                            g_look[ci].outfit = outfit.outfit_hash;
                            g_looks_dirty = true;
                        }
                        lap[4] = ms_now() - ta;
                        if (outfit.outfit_hash != 0) {
                            note_stage(s, stage = 6);
                            ta = ms_now();
                            ((FnApplyOutfit)(g_base + RVA_FN_APPLY_OUTFIT))(token, ped, 2, &outfit, 0, zero);
                            lap[5] = ms_now() - ta;
                        }
                    }
                }
            }
            if (!(g_skip & SKIP_ALPHA)) {
                note_stage(s, stage = 7);
                ta = ms_now();
                ((FnEntity)(g_base + RVA_FN_RESET_ALPHA))(ped);
                lap[6] += ms_now() - ta;
            }
            if (!s->customer && !(g_skip & SKIP_PROOF)) {
                note_stage(s, stage = 8);
                ta = ms_now();
                comp = ((FnDamageComp)(g_base + RVA_FN_DAMAGE_COMP))(ped);
                if (comp > 0x10000)
                    for (int i = 0; i < 6; i++) ((FnDamageFlag)(g_base + RVA_FN_DAMAGE_FLAG))(comp, proof[i], 1);
                lap[6] += ms_now() - ta;
            }
            if (!(g_skip & SKIP_TASKS)) {
                note_stage(s, stage = 10);
                ta = ms_now();
                ((FnScriptHandle)(g_base + RVA_FN_SCRIPT_HANDLE))(ped, s->handle, 2);
                lap[6] += ms_now() - ta;
            }
        }
    } __except (fault_note(GetExceptionInformation())) {
        pedlog(s, true, "creating him faulted at step %d (%s)", (int)stage, stage_name((int)stage));
        slot_release_model(s);
        note_remove();
        slot_fault(s, "creating him");
        return;
    }
    slot_release_model(s);
    if (g_looks_dirty) looks_save();
    if (ped <= 0x10000 || ent_id == 0) { slot_failed(s, "the game did not create him"); return; }
    s->ent = ped;
    s->ent_id = ent_id;
    s->age = 0;
    s->riding = false;
    s->gun = 0;                 /* 0.19.0: a new ped has no gun of ours, and is nobody's bodyguard yet */
    s->guard_armed = false;
    s->body_set = s->body_member = s->body_fight = s->body_car = false;
    s->body_foe[0] = s->body_foe[1] = 0;
    s->react_health = 0;
    s->sided = false;
    s->body_looks = s->body_far = s->body_follow = 0;
    s->act_state = s->act_next = 0;
    /* Stand there, ignore what goes on around, and stay in the world. A command that faults
     * is only skipped: he exists either way. */
    ta = ms_now();
    lap[7] = g_note_ms;
    if (s->handle[0] != 0) {
        tasks_ok = ped_native(s, RVA_NAT_BLOCK_EVENTS, 1, 0, NULL)
                && ped_native(s, RVA_NAT_STAND_STILL, (uint64_t)(uint32_t)-1, 0, NULL)
                && ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
        if (!(g_skip & SKIP_MISSION)) {
            note_stage(s, 11);
            if (!ped_native(s, RVA_NAT_MISSION_ENTITY, 1, 1, NULL)) pedlog(s, true, "the game would not take him as a kept ped");
        }
        {   /* 0.47.6: a hired worker is on your side from the moment he is made (0.47.5 did it two
             * seconds on, and drug_trap's sweep of a trap house took him away before that) */
            int w;
            for (w = 0; w < MAX_WORK; w++) if (g_work[w] == s) break;
            if (w < MAX_WORK) {
                __declspec(align(16)) uint64_t you[2] = { 0, 0 };
                __declspec(align(16)) uint64_t side[4] = { 0 };
                if (you_handle(you) && handle_native(you, RVA_NAT_REL_GROUP_OF, 0, 0, side) && (uint32_t)side[0] != 0)
                    ped_native(s, RVA_NAT_REL_GROUP, (uint32_t)side[0], 0, NULL);
            }
        }
    }
    note_stage(s, 9);
    g_guard = 150;           /* the note stays a few seconds more, in case the game closes late */
    lap[7] = ms_now() - ta - (g_note_ms - lap[7]);      /* the orders he is given, without the note's two writes */
    {   /* 0.58.2: how long he took to make, and where the time went (the game's own routines, and this plugin's note) */
        double all = ms_now() - t0;
        g_make_ms[0] += 1; g_make_ms[1] += all; g_make_ms[3] += g_note_ms;
        if (all > g_make_ms[2]) g_make_ms[2] = all;
        pedlog(s, !s->customer, "created at %.1f %.1f %.1f, outfit %08x, %s, steps left out %d; %.1f ms "
               "(body %.1f, look %.1f, into the world %.1f, outfit picked %.1f in %d, outfit on %.1f, small steps %.1f, orders %.1f, note %.1f)",
               s->pos[0], s->pos[1], s->pos[2],
               outfit.outfit_hash, s->handle[0] == 0 ? "no script handle" : tasks_ok ? "told to stand still" : "stand-still command faulted",
               g_skip, all, lap[0] + lap[1], lap[2], lap[3], lap[4], picks, lap[5], lap[6], lap[7], g_note_ms);
    }
}

static void slot_delete(Slot *s) {
    uint64_t ped = s->ent;
    if (s->wait > 0) { s->wait = 0; slot_release_model(s); }
    s->ent = 0;
    if (!ped_live(ped, s->ent_id)) return;
    ped_destroy(ped, s->ent_id);
    pedlog(s, !s->customer, "removed");
}

/* Tells a ped to wander off, by his handle. */
static bool wander_off(const uint64_t *handle) {
    return handle_native(handle, RVA_NAT_WANDER, float_bits(10.0f), 10, NULL)
        && handle_native(handle, RVA_NAT_KEEP_TASK, 1, 0, NULL);
}

/* 0.47.1 ("THE CUSTOMERS SHOULD GET IN THE CAR FROM THE OTHER SIDE AND NOT DRAGE ME OUT BUT I WANT
 * THEM TO ACTUALLY GET IN"): he first walks round to his own door, on the passenger side, and only
 * there is told to get in, so the game takes that door and plays the getting-in; no more putting
 * him in the seat at a two-door car. The offset is in the car's own terms: +x its right (the
 * passenger side), +y its front. Seat 1 is behind you, on your side: its door is not yours. */
#define RVA_NAT_FOLLOW_OFFSET   0x044c58a0ull   /* TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY(ped, entity, offset (16 bytes), pace, time, near, stay) */
#define RVA_NAT_OFFSET_WORLD    0x03c0bd10ull   /* ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS(entity, offset (16 bytes)) -> vector */
#define RIDE_DOOR_NEAR  4.5f                    /* 0.47.3: metres from the door point, on his side: the get-in takes over while he jogs */
#define RIDE_DOOR_MS    5000                    /* 0.47.3 (was 15 s; he once stood 3.6 m off for all of it): get in from where he is */
#define RIDE_SIDE_BY    1.0f                    /* 0.47.3: this much nearer his door than the other side's: he is on his side, get in now */
static void ride_door(int seat, float *off4) {
    off4[0] = seat == 1 ? -1.9f : 1.9f;
    off4[1] = seat == 0 ? 0.2f : -0.9f;
    off4[2] = off4[3] = 0.0f;
}

static void ride_enter(Slot *s, const char *why) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    s->ride_phase = 2;
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = s->car[0];
    args[3] = s->car[1];
    args[4] = 20000;                    /* the time he has, in milliseconds */
    args[5] = (uint64_t)(uint32_t)s->seat;
    args[6] = float_bits(2.0f);         /* pace: 0.47.3 ("make them get in the car faster"): a jog */
    args[7] = 1;                        /* pick it up again if interrupted */
    if (!native_run(RVA_NAT_ENTER_VEHICLE, args, NULL) || !ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL))
        pedlog(s, true, "the get-in command faulted");
    else logf_("customer: told to get into the car, seat %d (%s)", s->seat, why);
}

/* "V <car's handle> <seat>": the customer walks over to that car and gets into that seat.
 * Asked again for the same car and seat, nothing more is done (the script repeats itself). */
static void cust_ride(const uint64_t *car, int seat, bool warp) {
    __declspec(align(16)) uint64_t args[16] = { 0 };
    float off[4];
    Slot *s = &g_cust;
    if (s->ent == 0 || s->handle[0] == 0 || car[0] == 0 || seat < 0 || seat > 16) return;
    if (!ped_live(s->ent, s->ent_id)) return;
    s->ride_warp = warp;
    if (s->riding && s->car[0] == car[0] && s->car[1] == car[1] && s->seat == seat) return;
    s->ride_put = false;
    s->riding = true;
    s->car[0] = car[0];
    s->car[1] = car[1];
    s->seat = seat;
    s->ride_phase = 1;
    s->ride_since = GetTickCount64();
    ride_door(seat, off);
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = car[0];
    args[3] = car[1];
    memcpy(&args[4], off, sizeof off);
    args[6] = float_bits(2.0f);         /* pace: 0.47.3 ("faster"): a jog, and no stop before getting in */
    args[7] = (uint64_t)(uint32_t)-1;   /* for as long as it takes */
    args[8] = float_bits(0.5f);         /* towards the door: the get-in takes over before he stops */
    args[9] = 0;                        /* and no further */
    if (!native_run(RVA_NAT_FOLLOW_OFFSET, args, NULL) || !ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL)) {
        pedlog(s, true, "sending him round to his door faulted");
        ride_enter(s, "straight away: the walk to his door faulted");
        return;
    }
    logf_("customer: walking round to his door, seat %d (%s)", seat, warp ? "a two-door car" : "a four-door car");
}

/* 0.34.0 ("the customers still drag me out of the car when im in a two door"): the game's
 * get-in task may go through your door and pull you out. 0.47.1: he goes to his own door first
 * (above); should the game still have him pulling somebody out (PED::IS_PED_JACKING), he is put
 * in the seat (PED::SET_PED_INTO_VEHICLE) at that moment, as before. */
#define RVA_NAT_INTO_VEHICLE 0x04bf8ea0ull   /* PED::SET_PED_INTO_VEHICLE(ped, vehicle, seat) */
#define RVA_NAT_JACKING      0x04bd0e20ull   /* PED::IS_PED_JACKING(ped) -> bool */
static bool car_coords(const uint64_t *handle, float *at4);
static void cust_ride_step(void) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 }, car[4] = { 0, 0, 0, 0 };
    Slot *s = &g_cust;
    bool jack;
    if (g_state != 1 || (g_tick % 3 != 1 && !(s->riding && s->ride_phase == 1 && GetTickCount64() - s->ride_since < 100)) || !s->riding || s->ride_put || s->ent == 0 || s->handle[0] == 0 || s->car[0] == 0) return;
    if (!ped_live(s->ent, s->ent_id)) return;
    if (ped_native(s, RVA_NAT_IN_ANY_VEHICLE, 0, 0, ret) && (ret[0] & 0xff) != 0) return;     /* in: nothing to do */
    if (s->ride_phase == 1) {           /* 0.47.1: on his way round to his door */
        float off[4];
        ride_door(s->seat, off);
        args[0] = s->car[0];
        args[1] = s->car[1];
        memcpy(&args[2], off, sizeof off);
        if (!native_run(RVA_NAT_OFFSET_WORLD, args, car) || !car_coords(s->handle, his)) {
            ride_enter(s, "from where he is: his door could not be worked out");
            return;
        }
        {
            /* 0.47.2: he must be on his door's side of the car (nearer his door point than the
             * same point on the other side), so the game's get-in takes his door, not yours */
            __declspec(align(16)) float other[4] = { 0, 0, 0, 0 };
            float dx = his[0] - car[0], dy = his[1] - car[1], d = sqrtf(dx * dx + dy * dy), d2 = 1e9f;
            off[0] = -off[0];
            args[0] = s->car[0];
            args[1] = s->car[1];
            memcpy(&args[2], off, sizeof off);
            if (native_run(RVA_NAT_OFFSET_WORLD, args, other)) {
                float ex = his[0] - other[0], ey = his[1] - other[1];
                d2 = sqrtf(ex * ex + ey * ey);
            }
            if (fabsf(his[2] - car[2]) < 2.5f && ((d < RIDE_DOOR_NEAR && d < d2) || d + RIDE_SIDE_BY < d2))
                ride_enter(s, d < RIDE_DOOR_NEAR ? "near his door, on the passenger side" : "already on the passenger side");
            else if (GetTickCount64() - s->ride_since > RIDE_DOOR_MS) {
                logf_("customer: not at his door after %d s (%.1f m off)", RIDE_DOOR_MS / 1000, d);
                ride_enter(s, "from where he is");
            }
        }
        return;
    }
    ret[0] = 0;
    jack = ped_native(s, RVA_NAT_JACKING, 0, 0, ret) && (ret[0] & 0xff) != 0;
    if (!jack) return;
    memset(args, 0, sizeof args);
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = s->car[0];
    args[3] = s->car[1];
    args[4] = (uint64_t)(uint32_t)s->seat;
    s->ride_put = true;
    if (!native_run(RVA_NAT_INTO_VEHICLE, args, NULL)) { pedlog(s, true, "putting him in the seat faulted"); return; }
    logf_("customer: put in seat %d (the game had him pulling somebody out)", s->seat);
}

/* 0.58.5 ("theres still lag spikes when entering territories"): measured in the game, a block's
 * forty men made on their own gave 2 frames over 50 ms; made while the block before's forty had
 * just been told to walk off (up to 48 of them stayed, wandering, for the two minutes), 15 such
 * frames and one of 212 ms. So: a man who is sent off and is far from you is taken away at once,
 * and one who walks off is taken away as soon as he is that far. Nobody is taken away near you. */
static bool far_from_you(const uint64_t *handle, float metres) {
    static uint32_t at_tick = 0xFFFFFFFFu;
    static bool know;
    static float at[4];
    float his[4] = { 0, 0, 0, 0 };
    if (at_tick != g_tick) {
        uint64_t you[2] = { 0, 0 };
        at_tick = g_tick;
        know = you_handle(you) && car_coords(you, at);
    }
    if (!know || handle[0] == 0 || !car_coords(handle, his)) return false;
    return (his[0] - at[0]) * (his[0] - at[0]) + (his[1] - at[1]) * (his[1] - at[1]) > metres * metres;
}

/* Taken away on the spot (he is far off: see far_from_you). */
static void slot_gone(Slot *s) {
    ped_destroy(s->ent, s->ent_id);
    s->ent = 0;
    s->riding = false;
    s->handle[0] = s->handle[1] = 0;
}

/* A ped of the customers' kind is done with: he may move again, walks off (out of the car
 * first, if he was sent to one), and is removed a while later. Without `walk` he is left as
 * he is (a body). */
static void slot_leave(Slot *s, bool walk) {
    int i, oldest = 0;
    if (s->wait > 0) { s->wait = 0; slot_release_model(s); }      /* still loading: not needed any more */
    if (s->ent == 0) return;
    if (!ped_live(s->ent, s->ent_id)) { s->ent = 0; return; }
    for (i = 0; i < MAX_LEAVING; i++) {
        if (g_leaving[i].ent == 0) { oldest = i; break; }
        if (g_leaving[i].age > g_leaving[oldest].age) oldest = i;
    }
    if (g_leaving[oldest].ent != 0) ped_destroy(g_leaving[oldest].ent, g_leaving[oldest].ent_id);
    memset(&g_leaving[oldest], 0, sizeof g_leaving[oldest]);
    if (s->handle[0] != 0 && walk) {
        /* 0.53.3 ("after a deal the customer walks off not get agro"): the customer and his
         * guards stay deaf to what goes on around them as they leave (you stand there with a
         * weapon out, having just locked on to him). Everyone else may react again. */
        bool calm = s == &g_cust || strncmp(s->who, "guard", 5) == 0 || strncmp(s->who, "waiting customer", 16) == 0
                    || (g_dl_yield && strncmp(s->who, "dealer's man", 12) == 0);    /* 0.58.0: men who stood down stay so */
        bool ok = ped_native(s, RVA_NAT_BLOCK_EVENTS, calm ? 1 : 0, 0, NULL);
        if (s->riding) {
            /* Out of the car first; peds_step tells him to walk off once he is out. */
            ok = ok && ped_native(s, RVA_NAT_LEAVE_ANY_VEHICLE, 0, 0, NULL) && ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
            g_leaving[oldest].out = 1;
            g_leaving[oldest].handle[0] = s->handle[0];
            g_leaving[oldest].handle[1] = s->handle[1];
        } else ok = ok && wander_off(s->handle);
        if (!ok) pedlog(s, true, "the walk-off command faulted");
    }
    g_leaving[oldest].ent = s->ent;
    g_leaving[oldest].ent_id = s->ent_id;
    if (walk && s->handle[0] != 0) {        /* 0.58.5: kept, to see how far he has got */
        g_leaving[oldest].handle[0] = s->handle[0];
        g_leaving[oldest].handle[1] = s->handle[1];
    }
    if (!g_leave_quiet)
    logf_("%s: %s", s->who, !walk ? "left where he is" : s->riding ? "getting out of the car" : "walking off");
    s->ent = 0;
    s->riding = false;
    s->handle[0] = s->handle[1] = 0;
}

/* The customer's order is over. */
static void cust_walk(void) {
    g_hold = 0;
    g_walk_due = false;
    slot_leave(&g_cust, true);
}

/* A customer who is getting out of a car: once he is out (or after a while), he walks off. */
static void leaving_out(Leaving *l) {
    __declspec(align(16)) uint64_t in_car[2] = { 0, 0 };
    if (++l->out < OUT_FIRST_LOOK || (l->out % 20 != 0 && l->out < OUT_GIVE_UP)) return;
    if (!ped_live(l->ent, l->ent_id)) { l->out = 0; return; }
    if (l->out < OUT_GIVE_UP && handle_native(l->handle, RVA_NAT_IN_ANY_VEHICLE, 0, 0, in_car) && (in_car[0] & 0xFF) != 0) return;
    l->out = 0;
    if (!wander_off(l->handle)) logf_("customer: the walk-off command faulted");
    else logf_("customer: out of the car, walking off");
}

static void slot_spawn(Slot *s, float x, float y, float z, float heading, uint64_t model) {
    __declspec(align(16)) uint8_t zero16[16] = { 0 };
    uint32_t id = 0x3FFFFF, zero = 0;
    uint8_t loaded = 0;
    if (s->blocked || s->failures >= slot_max_failures(s) || s->vanished >= slot_max_vanished(s)) {
        if (!s->told) { s->told = true; logf_("%s: not creating him this session", s->who); }
        return;
    }
    if (s->wait > 0) return;
    if (ped_live(s->ent, s->ent_id)) {
        float dx = x - s->pos[0], dy = y - s->pos[1];
        if (!s->customer || dx * dx + dy * dy < 4.0f) return;
        if (s == &g_cust) cust_walk();  /* a new order somewhere else: the old customer leaves */
        else slot_leave(s, true);
    }
    if (s->ent != 0) {
        s->ent = 0;
        s->vanished++;
        pedlog(s, !s->customer, "the game removed him %d s after he was created%s", s->age / 43,
               s->vanished >= slot_max_vanished(s) ? " (no more tries this session)" : "");
        if (s->vanished >= slot_max_vanished(s)) return;
    }
    s->pos[0] = x; s->pos[1] = y; s->pos[2] = z;
    s->heading = heading;
    s->model = model;
    g_guard_cust = s->customer;
    note_stage(s, 0);
    {
    double t_ask = ms_now();        /* 0.58.2 */
    __try {
        ((FnModelId)(g_base + RVA_FN_MODEL_ID))(model, &id, 0);
        if ((id & 0x3FFFFF) == 0x3FFFFF) ((FnModelId)(g_base + RVA_FN_MODEL_ID))(model, &id, 1);
        if ((id & 0x3FFFFF) != 0x3FFFFF) {
            s->token = 0;
            s->asked_old = false;
            ((FnRequestPlain)(g_base + RVA_FN_REQUEST_PLAIN))(&s->token, &id, (const void *)(g_base + RVA_REQUEST_ASKER), &zero,
                                                             9, 1, 0, zero16);
            loaded = ((FnModelLoaded)(g_base + RVA_FN_MODEL_LOADED))(&s->token);
        }
    } __except (fault_note(GetExceptionInformation())) { note_remove(); slot_fault(s, "asking for his model"); return; }
    note_remove();
    if ((id & 0x3FFFFF) == 0x3FFFFF) { slot_failed(s, "the game does not know that ped model"); return; }
    s->model_id = id;
    pedlog(s, !s->customer, "model %016llx is number %x, %s (asked in %.1f ms)", (unsigned long long)model, id, loaded ? "loaded" : "loading", ms_now() - t_ask);
    }
    s->wait = 430;           /* about 10 seconds for the model to load, then the fallback */
    if (loaded) slot_create(s);
}

/* 0.17.0: the ped in `a` and everything about him goes to `b` and back; each keeps its name and
 * its tallies (failures, removals by the game, switched off). */
static void slot_trade(Slot *a, Slot *b) {
    Slot t = *a;
    const char *wa = a->who, *wb = b->who;
    int fa = a->failures, va = a->vanished, fb = b->failures, vb = b->vanished;
    bool ba = a->blocked, ta = a->told, bb = b->blocked, tb = b->told;
    *a = *b;
    *b = t;
    a->who = wa; a->failures = fa; a->vanished = va; a->blocked = ba; a->told = ta;
    b->who = wb; b->failures = fb; b->vanished = vb; b->blocked = bb; b->told = tb;
}

/* There is (or is being made) a ped of this slot within 4 m of x y. */
static bool slot_at(const Slot *s, float x, float y) {
    float dx = x - s->pos[0], dy = y - s->pos[1];
    return dx * dx + dy * dy < 16.0f && (s->wait > 0 || ped_live(s->ent, s->ent_id));
}

/* "CUST S" at x y: a waiting customer standing there is the customer from now on. */
static void wait_promote(float x, float y) {
    int i;
    if (g_cust.wait > 0 || ped_live(g_cust.ent, g_cust.ent_id)) return;
    g_cust.ent = 0;
    for (i = 0; i < MAX_WAIT; i++) {
        if (!slot_at(g_wait[i], x, y)) continue;
        slot_trade(&g_cust, g_wait[i]);
        logf_("customer: %s is the customer now", g_wait[i]->who);
        return;
    }
}

/* "CUST Q", "CUST E", "CUST X". */
static void wait_cmd(const char *m) {
    char hex[24];
    float x = 0, y = 0, z = 0, heading = 0;
    uint64_t model;
    int i, n = 0;
    Slot *w;
    if (m[0] == 'X') {
        for (i = 0; i < MAX_WAIT; i++) slot_leave(g_wait[i], true);
        return;
    }
    if (sscanf_s(m + 1, "%d", &n) != 1 || n < 1 || n > MAX_WAIT) return;
    w = g_wait[n - 1];
    if (m[0] == 'E') { slot_leave(w, true); return; }
    if (sscanf_s(m + 1, "%d %f %f %f %f %16s", &n, &x, &y, &z, &heading, hex, (unsigned)sizeof hex) != 6 || strlen(hex) != 16) return;
    if (!(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0 || g_cust.blocked || cust_off()) return;
    if (!g_cust.riding && slot_at(&g_cust, x, y) && g_cust.wait == 0) {
        /* The order under way was put back: its customer waits on. */
        slot_leave(w, true);
        slot_trade(&g_cust, w);
        logf_("customer: waits on as %s", w->who);
        return;
    }
    slot_spawn(w, x, y, z, heading, model);
}

/* 0.18.0: "CUST K", "CUST L", "CUST M": the crews of your corners.
 * 0.20.0: 15 of them (five a corner), "CUST K" with a seventh number: his idle clip; and
 * locking on to one + Triangle (key code 0x9A) now opens the scripts' crew menu ("Crew"). */
static void job_set(Slot *s, int role, const float *home);
static void corner_cmd(const char *m) {
    char hex[24];
    float x = 0, y = 0, z = 0, heading = 0, home[4] = { 0, 0, 0, 0 };
    uint64_t model;
    int i, n = 0, act = 0, got, role = 0, kit = 0;
    if (m[0] == 'M') {
        for (i = 0; i < MAX_CORNER; i++) slot_leave(g_corner[i], true);
        return;
    }
    if (sscanf_s(m + 1, "%d", &n) != 1 || n < 1 || n > MAX_CORNER) return;
    if (m[0] == 'L') { slot_leave(g_corner[n - 1], true); return; }
    /* 0.20.0: a seventh number, the idle clip he stands in (see crew_idle). */
    got = sscanf_s(m + 1, "%d %f %f %f %f %16s %d %d %f %f %f %f %d", &n, &x, &y, &z, &heading, hex, (unsigned)sizeof hex, &act,
                   &role, &home[0], &home[1], &home[2], &home[3], &kit);
    if (got < 6 || strlen(hex) != 16) return;
    if (got >= 13 && (kit & 2) && !(g_corner[n - 1]->kit & 2)) g_corner[n - 1]->buffed = false;     /* armour bought: given */
    g_corner[n - 1]->kit = got >= 13 ? kit & 3 : 0;     /* 0.27.0 */
    if (!(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0 || g_cust.blocked || cust_off()) return;
    g_corner[n - 1]->act = got >= 7 && act >= 1 && act <= 3 ? act : 0;
    job_set(g_corner[n - 1], got >= 12 ? role : 0, home);       /* 0.25.0 */
    looks_read();                               /* 0.21.0: the man who stood there before comes back */
    pool_add(model);
    if (g_look[n - 1].model != 0) model = g_look[n - 1].model;
    if (model_banned(model)) {                  /* 0.21.1: somebody you swapped out is not put there */
        uint64_t other = look_other(model, n - 1);
        if (other != 0) {
            logf_("%s: model %016llx was swapped out; model %016llx stands there", g_corner[n - 1]->who,
                  (unsigned long long)model, (unsigned long long)other);
            if (g_corner[n - 1]->ent != 0 && ped_live(g_corner[n - 1]->ent, g_corner[n - 1]->ent_id)) slot_leave(g_corner[n - 1], true);
            model = other;
            g_look[n - 1].model = other;
            g_look[n - 1].outfit = 0;
            g_looks_dirty = true;
        }
    }
    slot_spawn(g_corner[n - 1], x, y, z, heading, model);
}

/* The plain request did not bring the model in: ask once more the way the menu does. */
static void slot_ask_old(Slot *s) {
    uint8_t loaded = 0;
    s->asked_old = true;
    slot_release_model(s);
    if (g_state != 1) return;
    g_guard_cust = s->customer;
    note_stage(s, 0);
    __try {
        ((FnRequestModel)(g_base + RVA_FN_REQUEST_MODEL))(&s->token, s->model_id);
        loaded = ((FnModelLoaded)(g_base + RVA_FN_MODEL_LOADED))(&s->token);
    } __except (fault_note(GetExceptionInformation())) { note_remove(); slot_fault(s, "asking for his model the old way"); return; }
    note_remove();
    pedlog(s, true, "his model did not load by itself in 10 s; asked again the old way (%s)", loaded ? "loaded" : "loading");
    s->wait = 900;
    if (loaded) slot_create(s);
}

static void slot_step(Slot *s) {
    uint8_t loaded = 0;
    if (s->ent != 0 && ++s->age == 215 && !s->customer) {      /* about five seconds on: is he still there, and where? */
        __declspec(align(16)) float at[4] = { 0, 0, 0, 0 };
        if (!ped_live(s->ent, s->ent_id)) pedlog(s, true, "five seconds on he is gone again");
        else if (s->handle[0] != 0 && ped_native(s, RVA_NAT_ENTITY_COORDS, 0, 0, at))
            pedlog(s, true, "five seconds on he is at %.1f %.1f %.1f", at[0], at[1], at[2]);
        else pedlog(s, true, "five seconds on he is still there");
    }
    if (s->wait <= 0) return;
    __try { loaded = ((FnModelLoaded)(g_base + RVA_FN_MODEL_LOADED))(&s->token); }
    __except (fault_note(GetExceptionInformation())) { slot_fault(s, "checking his model"); return; }
    if (loaded) slot_create(s);
    else if (--s->wait == 0) {
        if (s->asked_old) slot_failed(s, "his model did not load in time");
        else slot_ask_old(s);
    }
}

/* Once a tick. */
static void peds_step(void) {
    int i;
    if (g_guard > 0 && --g_guard == 0) {
        int open = 0, k;
        note_remove();
        /* 0.53.4: a ped made cleanly: the steps' counts start again (every ped takes the same steps). */
        for (k = 0; k < 6; k++) if (g_step_strikes[k] != 0 && !(g_skip & (1 << k))) { g_step_strikes[k] = 0; open = 1; }
        if (open || (g_guard_cust ? g_cust_strikes != 0 : g_strikes != 0)) {
            if (g_guard_cust) g_cust_strikes = 0; else g_strikes = 0;
            skip_save();
        }
    }
    slot_step(&g_plug);
    slot_step(&g_cookman);
    for (i = 0; i < MAX_WORK; i++) slot_step(g_work[i]);
    work_tick();
    if (g_state == 1) slot_step(&g_cust);
    cust_ride_step();
    bank_caps_step();
    bank_watch_step();
    for (i = 0; i < MAX_WAIT && g_state == 1; i++) slot_step(g_wait[i]);
    for (i = 0; i < MAX_CORNER && g_state == 1; i++) slot_step(g_corner[i]);
    for (i = 0; i < MAX_RIVAL && g_state == 1; i++) slot_step(g_rival[i]);
    for (i = 0; i < MAX_BUY && g_state == 1; i++) slot_step(g_buy[i]);         /* 0.56.0 */
    if (g_state == 1) slot_step(&g_dealer);
    for (i = 0; i < MAX_DLG && g_state == 1; i++) slot_step(g_dlg[i]);
    for (i = 0; i < MAX_LEAVING && g_state == 1; i++) {
        if (g_leaving[i].ent != 0 && g_leaving[i].out > 0) leaving_out(&g_leaving[i]);
        if (g_leaving[i].ent != 0 && ++g_leaving[i].age >= LEAVING_TICKS) {
            ped_destroy(g_leaving[i].ent, g_leaving[i].ent_id);
            g_leaving[i].ent = 0;
        } else if (g_leaving[i].ent != 0 && g_leaving[i].out == 0 && g_leaving[i].handle[0] != 0
                   && (g_leaving[i].age + i * 2) % LEAVING_LOOK == 0 && far_from_you(g_leaving[i].handle, LEAVING_FAR)) {
            ped_destroy(g_leaving[i].ent, g_leaving[i].ent_id);     /* 0.58.5: far enough: gone */
            g_leaving[i].ent = 0;
        }
    }
}

static int hexval(char c);
static void sale_settings(const char *m);
static void sale_options(const char *m);
static void deal_text(const char *m);
static void handle_navi(const char *m);

/* ==== 0.11.0: markers on the map, the Plug's car, hand-overs ============================
 * Three things the scripts ask for with a line in vise.log, each on its own switch:
 *   "drug_dealer: MARK <n> <x> <y> <z> [style ...]"   a marker on the map (n: 1 the drop-off,
 *   "drug_dealer: MARK <n> off"                        2 the Plug); the styles are tried in turn
 *   "drug_dealer: PLUG C <model> <metres> <door>"     a car behind the Plug, that door open
 *   "drug_dealer: PLUG H <your ped> [way]"            the Plug hands something over to you
 *   "drug_dealer: CUST H <your ped> [way]"            the customer does
 * All of it is the game's own code, called as the game calls it, and none of it has been seen
 * working before 0.11.0 was installed. So each has a guard of its own, apart from the peds':
 * a note (scripts\.data\drug_extras.doing) is on disk while one of them runs and for five
 * seconds after. If the game closes with the note there, that thing is switched off from the
 * next start on (scripts\.data\drug_extras.off; delete the file to try again). A fault that is
 * caught switches it off for the session only. */
#define X_MARK 1
#define X_CAR  2
#define X_HAND 4
#define X_RISK 8      /* 0.12.0: robbers and rival gangs */
#define X_NAV  32     /* 0.15.0: a path on the satnav */
#define X_BODY 64     /* 0.19.0: bodyguards, and crews that fight for you */
#define X_ANIM 128    /* 0.20.0: the corner crews' idle clips */
#define X_REACT 256   /* 0.21.0: crews and bodyguards go for whoever hits them */
#define X_RIVAL 512   /* 0.22.0: rival corners */
#define X_DEALER 1024 /* 0.23.0: a dealer to rob */
#define X_FOE  2048  /* 0.23.1: looking for who fights you without the damage record */
#define X_SHOT 4096  /* 0.24.0: noticing you fire or aim (rivals turn on you, your crews join in) */
#define X_WALK 8192  /* 0.25.0: gangsters walking about their zone */
#define X_OBJ  16384 /* 0.41.0: props (a cooker, a pill press) put into the world */
#define X_WEAR 32768 /* 0.50.0: the straps of the bag you carry (not 16: an old note may still name that) */
#define X_ALL  (X_MARK | X_CAR | X_HAND | X_RISK | X_NAV | X_BODY | X_ANIM | X_REACT | X_RIVAL | X_DEALER | X_FOE | X_SHOT | X_WALK | X_OBJ | X_WEAR)   /* 0.13.10: the bag you wore (16) is gone */
#define RVA_FN_BLIP_DESC         0x029e9930ull   /* map marker: (descriptor, &style hash, &position) makes it */
#define RVA_FN_BLIP_DROP         0x058ef0b0ull   /* (descriptor) takes it off again */
#define RVA_VEH_POOL             0x0abbe8c8ull
#define RVA_FN_CREATE_VEHICLE    0x04abe250ull   /* (setup, 0x60 zero bytes, &answer) -> request number; answer 5 = taken */
#define RVA_NAT_DOOR_OPEN        0x04a92e20ull   /* VEHICLE::SET_VEHICLE_DOOR_OPEN(vehicle, door, loose, at once) */
#define RVA_NAT_DOOR_KEEP_OPEN   0x04a92ce0ull   /* VEHICLE::_SET_VEHICLE_DOOR_KEEP_OPEN(vehicle, door, on) */
#define RVA_NAT_DOOR_RATIO       0x04a86410ull   /* VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO(vehicle, door) -> 0 shut .. 1 open */
#define RVA_FN_DOOR_COMP         0x04f1bf10ull   /* (entity id) -> the vehicle's door list: count +0x24, entries +0x30, 0xc0 each, id +0x60 */
#define RVA_NAT_DELETE_DEFERRED  0x03c06f90ull   /* ENTITY::_DELETE_ENTITY_DEFERRED(entity) */
#define RVA_NAT_ENTITY_VISIBLE   0x03c14f80ull   /* ENTITY::SET_ENTITY_VISIBLE(entity, on) (0.53.3) */
#define RVA_NAT_DETACH           0x03c071e0ull   /* ENTITY::DETACH_ENTITY(entity, dynamic, collision) (0.50.1) */
#define RVA_NAT_HANDOVER         0x044bf850ull   /* TASK::_HANDOVER_ITEM_TO_PED(giver, receiver, way) */
#define RVA_NAT_HANDOVER_OK      0x044bfea0ull   /* TASK::_IS_HANDOVER_POSSIBLE(giver, receiver) */
#define RVA_NAT_TASK_HANDOVER    0x044c69c0ull   /* TASK::_TASK_HANDOVER(ped, 0x60 bytes) -> bool: what the game's scripts use */
#define RVA_FN_HANDOVER_REASON   0x036c4870ull   /* (giver entity, receiver entity) -> 1 = possible, else the game's reason */
#define RVA_NAT_CARGO_OPEN       0x04a8ea40ull   /* VEHICLE::_SET_CARGO_COMPARTMENT_OPEN(vehicle, open, at once, which -1) */
#define OFF_ENTITY_KIND   0x30                   /* 2 = a vehicle */
#define OFF_MODEL_KEY     0x60                   /* in the model's record: its 64-bit name hash */

static int      g_x_off;            /* switched off for good (the file) */
static int      g_x_session;        /* switched off for this session (a caught fault) */
static int      g_x_now, g_x_guard; /* what the note names, and the ticks until it goes */
/* 0.53.4 (players: pots, cook gear and bags invisible, only the straps show): the game closing
 * ONCE within five seconds of a prop being asked for switched props off for good, and nothing
 * on screen said so. The same went for every other extra. Now a thing is only switched off
 * after GUARD_STRIKES closes in a row with its note there and no clean use in between, and
 * what an older plugin switched off is on again. The file: "2 <off> <16 counts, by bit>". */
static int      g_x_strikes[16];
static wchar_t  g_x_note[MAX_PATH * 2], g_x_skip[MAX_PATH * 2];

static void x_names(int bits, char *out, size_t size) {
    _snprintf_s(out, size, _TRUNCATE, "%s%s%s%s%s%s%s%s%s%s%s%s%s%s", bits & X_MARK ? " map markers" : "", bits & X_CAR ? " cars" : "",
                bits & X_HAND ? " hand-overs" : "", bits & X_RISK ? " robbers, gangs, guards" : "", bits & X_NAV ? " the satnav path" : "",
                bits & X_BODY ? " bodyguards" : "", bits & X_ANIM ? " crew animations" : "",
                bits & X_REACT ? " hitting back" : "", bits & X_RIVAL ? " rival corners" : "", bits & X_DEALER ? " dealers" : "", bits & X_FOE ? " finding who fights you" : "",
                bits & X_SHOT ? " noticing your shots" : "", bits & X_WALK ? " gangsters walking about" : "", bits & X_OBJ ? " props" : "");
    if (bits & X_WEAR) strncat_s(out, size, " bag straps", _TRUNCATE);
}

static void x_save(void) {
    char text[200];
    int n = _snprintf_s(text, sizeof text, _TRUNCATE, "%d %d", GUARD_FORMAT, g_x_off), i;
    for (i = 0; i < 16 && n > 0 && n < (int)sizeof text - 8; i++) {
        int k = _snprintf_s(text + n, sizeof text - n, _TRUNCATE, " %d", g_x_strikes[i]);
        if (k < 0) break;
        n += k;
    }
    file_put(g_x_skip, text);
}

static bool x_on(int what) { return g_state == 1 && !((g_x_off | g_x_session) & what) && g_x_note[0] != 0; }

static void x_begin(int what) {
    char text[16];
    /* 0.58.1: the note is only written when it has something new to say (it is there, saying
     * g_x_now, for as long as g_x_guard runs), and without the flush (see file_put_soon). In a
     * fight it was written again for every man every few looks. */
    if (g_x_guard <= 0 || (g_x_now & what) != what) {
        g_x_now |= what;
        _snprintf_s(text, sizeof text, _TRUNCATE, "%d", g_x_now);
        file_put_soon(g_x_note, text);
    }
    if (g_x_guard < 215) g_x_guard = 215;       /* five seconds (a longer wait under way stays) */
}

static void x_step(void) {
    if (g_x_guard > 0 && --g_x_guard == 0) {
        int i, open = 0;
        DeleteFileW(g_x_note);
        /* 0.53.4: used and the game is still up: its count starts again */
        for (i = 0; i < 16; i++) if ((g_x_now & (1 << i)) && g_x_strikes[i] != 0 && !(g_x_off & (1 << i))) { g_x_strikes[i] = 0; open = 1; }
        if (open) x_save();
        g_x_now = 0;
    }
}

static void x_fault(int what, const char *doing) {
    char names[176];
    g_x_session |= what;
    x_names(what, names, sizeof names);
    logf_("%s faulted:%s left alone for the rest of this session", doing, names);
}

/* At start. (With paths: the test's own files.) */
static void x_read(const wchar_t *note, const wchar_t *skip) {
    char text[200], names[240];
    int was = 0, i;
    if (note) {
        wcscpy_s(g_x_note, MAX_PATH * 2, note);
        wcscpy_s(g_x_skip, MAX_PATH * 2, skip);
    } else if (!data_path(g_x_note, L"drug_extras.doing") || !data_path(g_x_skip, L"drug_extras.off")) {
        g_x_note[0] = 0;
        return;
    }
    g_x_off = g_x_session = g_x_now = g_x_guard = 0;
    memset(g_x_strikes, 0, sizeof g_x_strikes);
    if (file_get(g_x_skip, text, sizeof text)) {
        char *at = text, *end = text;
        long v[18] = { 0 };
        int got = 0;
        while (got < 18) {
            v[got] = strtol(at, &end, 10);
            if (end == at) break;
            got++;
            at = end;
        }
        if (got >= 2 && v[0] == GUARD_FORMAT) {
            g_x_off = (int)v[1] & X_ALL;
            for (i = 0; i < 16 && i + 2 < got; i++) g_x_strikes[i] = (int)v[i + 2];
        } else {                                /* 0.53.4: written under the old rule (one close was enough) */
            x_names((got >= 1 ? (int)v[0] : 0) & X_ALL, names, sizeof names);
            DeleteFileW(g_x_skip);
            if (names[0]) logf_("extras: an older plugin had switched off:%s: on again (0.53.4)", names);
        }
    }
    if (file_get(g_x_note, text, sizeof text)) {
        int off_now = 0;
        DeleteFileW(g_x_note);
        /* (A note of 16 alone is from the bag of 0.13.0 - 0.13.9, which is gone: nothing to switch off.) */
        if (sscanf_s(text, "%d", &was) != 1 || ((was & (X_ALL)) == 0 && was != 16)) was = X_ALL;
        was &= X_ALL;
        for (i = 0; i < 16; i++) if ((was & (1 << i)) && ++g_x_strikes[i] >= GUARD_STRIKES) off_now |= 1 << i;
        g_x_off |= off_now;
        x_save();
        x_names(was, names, sizeof names);
        logf_("extras: last session the game closed right after this was used:%s (counted: a thing is only switched off after %d in a row)", names, GUARD_STRIKES);
    }
    if (g_x_off) {
        x_names(g_x_off, names, sizeof names);
        logf_("extras: switched off:%s (delete scripts\\.data\\drug_extras.off to try again)", names);
    }
}

/* "<32 hex digits>": a script handle as the scripts write it. */
static bool hex_handle(const char *m, uint64_t *out2) {
    uint8_t bytes[16];
    for (int i = 0; i < 16; i++) {
        int hi = hexval(m[i * 2]), lo = hi < 0 ? -1 : hexval(m[i * 2 + 1]);
        if (lo < 0) return false;
        bytes[i] = (uint8_t)(hi * 16 + lo);
    }
    memcpy(out2, bytes, 16);
    return true;
}

/* ---- Markers on the map ----
 * The game's script command for a marker at a place (MAP::BLIP_ADD_FOR_COORDS) first makes a
 * small record whose making puts the marker on the map, and only then ties it to the running
 * script, which a plugin does not have. The plugin makes that record itself and keeps it; taking
 * the marker off is the record's own routine. A marker's look is its style, a name hashed in
 * lower case ("blip_style_objective" is what the game's scripts use for where to go). A style
 * the game does not know makes no marker, so several can be tried. */
#define MARKS 2
#define MARK_STYLES "objective waypoint destination mission poi debug_pink"
typedef struct { uint8_t desc[0x80]; float pos[3]; bool on; int misses; } Mark;
__declspec(align(16)) static Mark g_marks[MARKS];
typedef void *(*FnBlipDesc)(void *desc, const uint32_t *style, const float *pos4);
typedef void  (*FnBlipDrop)(void *desc);

/* The game's hash of "blip_style_<name>", lower case. */
static uint32_t style_hash(const char *name, size_t len) {
    char text[64];
    uint32_t h = 0;
    size_t n, i;
    if (len == 0 || len > 40) return 0;
    memcpy(text, "blip_style_", 11);
    memcpy(text + 11, name, len);
    n = len + 11;
    for (i = 0; i < n; i++) {
        char c = text[i];
        if (c >= 'A' && c <= 'Z') c += 32;
        if (!((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_')) return 0;
        h += (uint8_t)c; h += h << 10; h ^= h >> 6;
    }
    h += h << 3; h ^= h >> 11; h += h << 15;
    return h;
}

static void mark_drop(int n) {
    Mark *k = &g_marks[n];
    if (!k->on) return;
    k->on = false;
    __try { ((FnBlipDrop)(g_base + RVA_FN_BLIP_DROP))(k->desc); }
    __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_MARK, "taking a marker off the map"); return; }
    logf_("map: marker %d taken off", n + 1);
}

static void handle_mark(const char *m) {
    __declspec(align(16)) float pos[4] = { 0, 0, 0, 0 };
    const char *names;
    Mark *k;
    int n = 0, used = 0;
    if (sscanf_s(m, "%d %n", &n, &used) < 1 || n < 1 || n > MARKS || used == 0) return;
    m += used;
    k = &g_marks[n - 1];
    if (m[0] == 'o') { if (g_state == 1) mark_drop(n - 1); return; }
    used = 0;
    if (sscanf_s(m, "%f %f %f %n", &pos[0], &pos[1], &pos[2], &used) < 3) return;
    if (!(pos[0] > -100000.0f && pos[0] < 100000.0f && pos[1] > -100000.0f && pos[1] < 100000.0f && pos[2] > -2000.0f && pos[2] < 5000.0f)) return;
    if (!x_on(X_MARK)) return;
    if (k->on && fabsf(k->pos[0] - pos[0]) < 0.5f && fabsf(k->pos[1] - pos[1]) < 0.5f) return;
    mark_drop(n - 1);
    if (!x_on(X_MARK) || k->misses >= 3) return;
    names = used > 0 && m[used] > ' ' ? m + used : MARK_STYLES;
    x_begin(X_MARK);
    while (*names) {
        const char *end = names;
        uint32_t hash;
        while (*end > ' ') end++;
        hash = style_hash(names, (size_t)(end - names));
        if (hash != 0) {
            memset(k->desc, 0, sizeof k->desc);
            __try { ((FnBlipDesc)(g_base + RVA_FN_BLIP_DESC))(k->desc, &hash, pos); }
            __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_MARK, "putting a marker on the map"); return; }
            if (*(uint32_t *)(k->desc + 0x10) != 0) {
                k->on = true;
                k->misses = 0;
                memcpy(k->pos, pos, sizeof k->pos);
                logf_("map: marker %d at %.1f %.1f %.1f, style %.*s (the game's number for it: %u)", n, pos[0], pos[1], pos[2],
                      (int)(end - names), names, *(uint32_t *)(k->desc + 0x10));
                return;
            }
        }
        names = end;
        while (*names == ' ') names++;
    }
    k->misses++;
    logf_("map: the game made no marker (it knows none of these styles)%s", k->misses >= 3 ? "; not tried again this session" : "");
}

/* ---- The Plug's car ----
 * Made the way the trainer (vise-menu.asi) makes its vehicles: the game is handed a filled-in
 * form and makes the vehicle a little later, by itself. The plugin then looks through the
 * game's list of vehicles for one that was not there before, is that model and stands at the
 * spot: that is the car. It is told to stay, and its door is opened and kept open. */
typedef struct {
    uint64_t handle[2];
    uint64_t ent, model;
    uint32_t model_id, token;
    float    pos[3], heading;
    int      wait;              /* ticks left for the model to load */
    int      look;              /* ticks left to find the car the game was asked for */
    int      door, failures;
    int      door_due;          /* ticks until its door is looked at (0 = no more) */
    int      door_tries;        /* times it was told to open */
    int      door_id;           /* the door the game knows it by, -1 = not found out yet */
    bool     asked_old, told;
} Car;
typedef struct { uint64_t storage, flags; uint32_t elem, count, mask; } Pool;
typedef int32_t (*FnCreateVehicle)(const uint8_t *setup, const uint8_t *more, int32_t *answer);
#define VEH_SNAP_MAX 0x4000
/* 0.13.0: two cars, the Plug's and a big customer's. All the car routines work on the one
 * g_c points at; it points at the Plug's except while the other one is seen to. */
__declspec(align(16)) static Car g_car_plug;
__declspec(align(16)) static Car g_car_crew;
__declspec(align(16)) static Car g_car_cook;     /* 0.42.0: the Cook's van */
__declspec(align(16)) static Car g_car_drive;   /* 0.28.0: a gang's drive-by car */
static bool g_drive_done;                       /* the scripts are done with it: it goes once you are away */
static Car *g_c = &g_car_plug;
#define g_car (*g_c)
static uint32_t g_veh_snap[VEH_SNAP_MAX], g_veh_snap_n;

static bool veh_pool(Pool *p) {
    uint64_t pool = rd64(g_base + RVA_VEH_POOL);
    if (pool <= 0x10000) return false;
    p->storage = rd64(pool + 0x00);
    p->elem = rd32(pool + 0x08);
    p->count = rd32(pool + 0x0c);
    p->flags = rd64(pool + 0x28);
    p->mask = rd32(pool + 0x30);
    return p->storage > 0x10000 && p->flags > 0x10000 && p->elem == 0x100 && p->count >= 1 && p->count <= VEH_SNAP_MAX && p->mask != 0;
}

/* Is the vehicle in that slot of the list in use, a vehicle, and of the car's model? */
static bool veh_is_car(const Pool *p, uint32_t i, uint32_t *flags) {
    uint64_t ent = p->storage + (uint64_t)i * p->elem, info;
    uint32_t fl = 0;
    uint8_t kind = 0;
    if (!rd(p->flags + (uint64_t)i * 4, &fl, 4) || (fl & p->mask) != p->mask) return false;
    if (flags) *flags = fl;
    if (!rd(ent + OFF_ENTITY_KIND, &kind, 1) || kind != 2) return false;
    info = rd64(ent + OFF_ENTITY_MODEL);
    return info > 0x10000 && rd64(info + OFF_MODEL_KEY) == g_car.model;
}

static bool car_live(void) {
    Pool p;
    uint64_t off;
    if (g_car.ent == 0 || g_car.handle[0] == 0 || !veh_pool(&p) || g_car.ent < p.storage) return false;
    off = g_car.ent - p.storage;
    return off % p.elem == 0 && off / p.elem < p.count && veh_is_car(&p, (uint32_t)(off / p.elem), NULL);
}

static void car_release_model(void) {
    if ((g_car.token & 0x3FFF) != 0) {
        __try { ((FnReleaseModel)(g_base + RVA_FN_RELEASE_MODEL))(&g_car.token); }
        __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_CAR, "releasing the car's model"); }
    }
    g_car.token = 0;
}

static void car_failed(const char *why) {
    g_car.wait = g_car.look = 0;
    g_car.failures++;
    car_release_model();
    logf_("car: %s%s", why, g_car.failures >= 3 ? " (no more tries this session)" : "");
}

static bool car_coords(const uint64_t *handle, float *at4) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) float at[4] = { 0, 0, 0, 0 };
    args[0] = handle[0];
    args[1] = handle[1];
    args[2] = 1;
    if (!native_run(RVA_NAT_ENTITY_COORDS, args, at)) return false;
    memcpy(at4, at, sizeof at);
    return true;
}

static void car_delete(void) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    if (g_car.wait > 0) car_release_model();
    g_car.wait = g_car.look = 0;
    if (car_live()) {
        args[0] = g_car.handle[0];
        args[1] = g_car.handle[1];
        if (!native_run(RVA_NAT_DELETE_DEFERRED, args, NULL)) x_fault(X_CAR, "removing the car");
        else logf_("car: removed");
    }
    g_car.ent = 0;
    g_car.handle[0] = g_car.handle[1] = 0;
}

/* The model is loaded: remember which vehicles there are, then ask the game for one more. */
static void car_create(void) {
    __declspec(align(16)) uint8_t setup[0xC0];
    __declspec(align(16)) uint8_t more[0x60];
    Pool p;
    int32_t answer = -1, request = -1, minus = -1, nine = 9;
    float zero = 0.0f, three = 3.0f;
    uint64_t list;
    uint32_t i;
    g_car.wait = 0;
    if (!veh_pool(&p)) { car_failed("the game's list of vehicles is not where it should be"); return; }
    g_veh_snap_n = p.count;
    for (i = 0; i < p.count; i++) if (!rd(p.flags + (uint64_t)i * 4, &g_veh_snap[i], 4)) g_veh_snap[i] = 0;
    /* The form, filled in as the trainer fills it in. */
    memset(setup, 0, sizeof setup);
    memset(more, 0, sizeof more);
    list = (uint64_t)(setup + 0x70);
    memcpy(setup + 0x00, &g_car.model, 8);
    memcpy(setup + 0x1c, &minus, 4);
    memcpy(setup + 0x20, g_car.pos, 12);
    memcpy(setup + 0x2c, &zero, 4);
    memcpy(setup + 0x30, &g_car.heading, 4);
    setup[0x3a] = 1;
    setup[0x45] = 1;
    memcpy(setup + 0x54, &three, 4);
    memcpy(setup + 0x60, &nine, 4);
    memcpy(setup + 0x68, &list, 8);
    memcpy(setup + 0xb4, &minus, 4);
    x_begin(X_CAR);
    __try { request = ((FnCreateVehicle)(g_base + RVA_FN_CREATE_VEHICLE))(setup, more, &answer); }
    __except (EXCEPTION_EXECUTE_HANDLER) { car_release_model(); x_fault(X_CAR, "asking the game for the car"); return; }
    if (answer != 5 || request == -1) {
        logf_("car: the game's answer was %d, request %d", answer, request);
        car_failed("the game would not make the car");
        return;
    }
    g_car.look = 650;            /* fifteen seconds for it to appear */
    logf_("car: asked for at %.1f %.1f %.1f facing %.0f (request %d)", g_car.pos[0], g_car.pos[1], g_car.pos[2], g_car.heading, request);
}

/* The car's doors as the game numbers them (each door has an id of its own; a door command
 * with a number no door has does nothing). -1 = reading them faulted. */
typedef uint64_t (*FnDoorComp)(uint32_t id);
static int car_door_ids(int *ids, int max) {
    int n = 0, i, count;
    uint64_t comp, arr;
    __try {
        comp = ((FnDoorComp)(g_base + RVA_FN_DOOR_COMP))(*(uint32_t *)(g_car.ent + 0x9c));
        if (comp == 0) return 0;
        count = *(int32_t *)(comp + 0x24);
        arr = *(uint64_t *)(comp + 0x30);
        if (count <= 0 || count > 32 || arr < 0x10000) return 0;
        for (i = 0; i < count && n < max; i++) ids[n++] = *(int32_t *)(arr + (uint64_t)i * 0xc0 + 0x60);
    } __except (EXCEPTION_EXECUTE_HANDLER) { return -1; }
    return n;
}
/* Which door to open: the one asked for if the car has it, else its last one (the boot is the
 * last door in the game's numbering). */
static int car_door_pick(const int *ids, int n, int asked) {
    int i, top = -1;
    for (i = 0; i < n; i++) {
        if (ids[i] == asked) return asked;
        if (ids[i] > top) top = ids[i];
    }
    return top;
}
static float car_door_ratio(int door) {
    __declspec(align(16)) uint64_t ret[2] = { 0, 0 };
    float r = -1.0f;
    if (!handle_native(g_car.handle, RVA_NAT_DOOR_RATIO, (uint64_t)(uint32_t)door, 0, ret)) return -1.0f;
    memcpy(&r, ret, sizeof r);
    return r;
}
/* Once a tick: the door. Half a second after the car appeared, and then until it is open
 * (six tries), then every ten seconds a look whether it still is. */
static void car_door_step(void) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    int ids[32], n, i, pick;
    char list[200];
    size_t used = 0;
    float ratio;
    bool at_once;
    if (g_car.door < 0 || g_car.door_due <= 0 || --g_car.door_due > 0) return;
    if (!x_on(X_CAR) || !car_live()) return;
    n = car_door_ids(ids, 32);
    if (n < 0) { x_fault(X_CAR, "reading the car's doors"); return; }
    if (n == 0) {
        if (++g_car.door_tries < 40) g_car.door_due = 43;
        else logf_("car: the game gives it no doors to open");
        return;
    }
    pick = car_door_pick(ids, n, g_car.door);
    if (g_car.door_id != pick) {
        list[0] = 0;
        for (i = 0; i < n && used + 8 < sizeof list; i++) used += (size_t)sprintf_s(list + used, sizeof list - used, " %d", ids[i]);
        logf_("car: the game numbers its doors%s; door %d is opened (%d was asked for)", list, pick, g_car.door);
        g_car.door_id = pick;
        g_car.door_tries = 0;
    }
    ratio = car_door_ratio(pick);
    if (ratio >= 0.5f) {
        if (g_car.door_tries >= 0) { logf_("car: door %d is open (%.2f)", pick, ratio); g_car.door_tries = -1; }
        g_car.door_due = 430;
        return;
    }
    if (g_car.door_tries < 0) g_car.door_tries = 0;      /* it was open and is shut again */
    if (g_car.door_tries >= 6) { logf_("car: door %d would not open (it is at %.2f)", pick, ratio); return; }
    at_once = g_car.door_tries % 2 == 0;
    x_begin(X_CAR);
    args[0] = g_car.handle[0];
    args[1] = g_car.handle[1];
    args[2] = (uint64_t)(uint32_t)pick;
    args[3] = 0;                     /* not loose */
    args[4] = at_once ? 1 : 0;
    if (!native_run(RVA_NAT_DOOR_OPEN, args, NULL) || !handle_native(g_car.handle, RVA_NAT_DOOR_KEEP_OPEN, (uint64_t)(uint32_t)pick, 1, NULL)) {
        logf_("car: the door command faulted");
        return;
    }
    if (g_car.door_tries >= 2) {
        args[2] = 1;                 /* open */
        args[3] = 1;                 /* at once */
        args[4] = (uint64_t)(uint32_t)-1;
        native_run(RVA_NAT_CARGO_OPEN, args, NULL);
    }
    logf_("car: door %d was at %.2f, told to open (%s%s)", pick, ratio, at_once ? "at once" : "swinging", g_car.door_tries >= 2 ? ", and as a cargo space" : "");
    g_car.door_tries++;
    g_car.door_due = 65;
}

/* The car is there: it stays; its door is seen to a moment later. */
static void car_ready(uint64_t ent, const uint64_t *handle, const float *at) {
    bool kept;
    g_car.ent = ent;
    g_car.handle[0] = handle[0];
    g_car.handle[1] = handle[1];
    g_car.look = 0;
    g_car.failures = 0;
    g_car.door_due = 20;
    g_car.door_tries = 0;
    g_car.door_id = -1;
    car_release_model();
    x_begin(X_CAR);
    kept = handle_native(handle, RVA_NAT_MISSION_ENTITY, 1, 1, NULL);
    logf_("car: it stands at %.1f %.1f %.1f; %s", at[0], at[1], at[2], kept ? "told to stay" : "the stay command faulted");
}
static void car_look(void) {
    __declspec(align(16)) uint64_t handle[2];
    float at[4];
    Pool p;
    uint32_t i, fl;
    if (!veh_pool(&p)) return;
    for (i = 0; i < p.count; i++) {
        uint64_t ent = p.storage + (uint64_t)i * p.elem;
        float dx, dy;
        if (!veh_is_car(&p, i, &fl)) continue;
        if (i < g_veh_snap_n && g_veh_snap[i] == fl) continue;      /* it was there before */
        handle[0] = handle[1] = 0;
        __try { ((FnScriptHandle)(g_base + RVA_FN_SCRIPT_HANDLE))(ent, handle, 2); }
        __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_CAR, "asking for the car's handle"); g_car.look = 0; return; }
        if (handle[0] == 0 || !car_coords(handle, at)) continue;
        dx = at[0] - g_car.pos[0];
        dy = at[1] - g_car.pos[1];
        if (dx * dx + dy * dy > 12.0f * 12.0f) continue;
        car_ready(ent, handle, at);
        return;
    }
}

/* Is the other car being looked for in the game's list? (The list of the vehicles that were
 * there before is one for both: a car is asked for only when the other has been found.) */
static bool car_other_looks(void) {
    return (g_c != &g_car_plug && g_car_plug.look > 0) || (g_c != &g_car_crew && g_car_crew.look > 0) || (g_c != &g_car_drive && g_car_drive.look > 0)
        || (g_c != &g_car_cook && g_car_cook.look > 0);
}

/* 0.59.0 ("his van crushes you half the time spawning in after you already arrived"): is there
 * room for the Cook's van right now? Not while you are within 4.5 m of where its middle goes on
 * foot, or 9 m in a vehicle. Its model stays asked for; it is made once you are out of the way.
 * The other cars are made as before. */
#define VAN_KEEP_FOOT 4.5f      /* 0.59.0 */
#define VAN_KEEP_CAR  9.0f      /* 0.59.0 */
static bool car_room(void) {    /* 0.59.0 */
    __declspec(align(16)) uint64_t you[2] = { 0, 0 };
    __declspec(align(16)) uint64_t in_car[2] = { 0, 0 };
    float at[4], dx, dy, keep = VAN_KEEP_FOOT;
    static bool said;
    if (g_c != &g_car_cook) return true;
    if (!you_handle(you) || !car_coords(you, at)) return true;
    if (handle_native(you, RVA_NAT_IN_ANY_VEHICLE, 0, 0, in_car) && (in_car[0] & 0xFF) != 0) keep = VAN_KEEP_CAR;
    dx = at[0] - g_car.pos[0];
    dy = at[1] - g_car.pos[1];
    if (dx * dx + dy * dy >= keep * keep) { said = false; return true; }
    if (!said) { said = true; logf_("car: you are where the Cook's van goes (%.1f m from its middle); it is made when you are out of the way", sqrtf(dx * dx + dy * dy)); }
    return false;
}

/* Once a tick, for each car. */
static void car_step_one(void) {
    uint8_t loaded = 0;
    car_door_step();
    if (g_car.look > 0) {
        if (g_car.look % 5 == 0) car_look();
        if (g_car.look > 0 && --g_car.look == 0) car_failed("the game was asked for the car, but none appeared");
        return;
    }
    if (g_car.wait <= 0) return;
    __try { loaded = ((FnModelLoaded)(g_base + RVA_FN_MODEL_LOADED))(&g_car.token); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_car.wait = 0; x_fault(X_CAR, "checking the car's model"); return; }
    if (loaded) { if (!car_other_looks() && car_room()) car_create(); return; }      /* 0.59.0: car_room */
    if (--g_car.wait > 0) return;
    if (g_car.asked_old) { car_failed("its model did not load in time"); return; }
    /* Once more, the way the game's own script command asks. */
    g_car.asked_old = true;
    car_release_model();
    __try {
        ((FnRequestModel)(g_base + RVA_FN_REQUEST_MODEL))(&g_car.token, g_car.model_id);
        loaded = ((FnModelLoaded)(g_base + RVA_FN_MODEL_LOADED))(&g_car.token);
    } __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_CAR, "asking for the car's model again"); return; }
    g_car.wait = 900;
    if (loaded && !car_other_looks() && car_room()) car_create();       /* 0.59.0: car_room */
}
static void car_step(void) {
    if (g_state != 1) return;
    g_c = &g_car_drive;             /* 0.28.0 */
    car_step_one();
    if (g_drive_done && (g_car.wait > 0 || g_car.look > 0)) { car_release_model(); g_car.wait = g_car.look = 0; g_car.ent = 0; }
    if (g_drive_done && g_car.ent != 0 && g_tick % 43 == 7) {
        __declspec(align(16)) uint64_t you[2] = { 0, 0 };
        __declspec(align(16)) float at[4], car[4];
        if (!car_live()) g_car.ent = 0;
        else if (you_handle(you) && car_coords(you, at) && car_coords(g_car.handle, car)
                 && (at[0] - car[0]) * (at[0] - car[0]) + (at[1] - car[1]) * (at[1] - car[1]) > 150.0f * 150.0f) car_delete();
    }
    if (g_drive_done && g_car.ent == 0) g_drive_done = false;
    g_c = &g_car_crew;
    car_step_one();
    g_c = &g_car_cook;
    car_step_one();
    g_c = &g_car_plug;
    car_step_one();
}

/* Where the car goes: `back` metres behind the Plug, its rear towards him. (A heading is in
 * degrees, 0 = north, turning left; "forward" is then (-sin, cos).) */
static void car_spot(const float *plug_pos, float plug_heading, float back, float *pos, float *heading) {
    float rad = plug_heading * 0.01745329252f;
    pos[0] = plug_pos[0] + sinf(rad) * back;
    pos[1] = plug_pos[1] - cosf(rad) * back;
    pos[2] = plug_pos[2];
    *heading = fmodf(plug_heading + 180.0f, 360.0f);
}

/* The car's model, door, spot and heading are set: its model is asked for. */
static void car_ask(void) {
    __declspec(align(16)) uint8_t zero16[16] = { 0 };
    uint32_t id = 0x3FFFFF, zero = 0;
    uint8_t loaded = 0;
    uint64_t model = g_car.model;
    x_begin(X_CAR);
    __try {
        ((FnModelId)(g_base + RVA_FN_MODEL_ID))(model, &id, 0);
        if ((id & 0x3FFFFF) == 0x3FFFFF) ((FnModelId)(g_base + RVA_FN_MODEL_ID))(model, &id, 1);
        if ((id & 0x3FFFFF) != 0x3FFFFF) {
            g_car.token = 0;
            g_car.asked_old = false;
            ((FnRequestPlain)(g_base + RVA_FN_REQUEST_PLAIN))(&g_car.token, &id, (const void *)(g_base + RVA_REQUEST_ASKER), &zero, 9, 1, 0, zero16);
            loaded = ((FnModelLoaded)(g_base + RVA_FN_MODEL_LOADED))(&g_car.token);
        }
    } __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_CAR, "asking for the car's model"); return; }
    if ((id & 0x3FFFFF) == 0x3FFFFF) { car_failed("the game does not know that vehicle model"); return; }
    g_car.model_id = id;
    logf_("car: model %016llx is number %x, %s", (unsigned long long)model, id, loaded ? "loaded" : "loading");
    g_car.wait = 430;
    if (loaded && !car_other_looks() && car_room()) car_create();       /* 0.59.0: car_room */
}

/* "C <model, 16 hex digits> <metres behind the Plug> <door, -1 = none>" */
static void car_want(const char *m) {
    char hex[24];
    float back = 0, at[4];
    int door = -1;
    uint64_t model;
    const Slot *who = g_for_cook ? &g_cookman : &g_plug;       /* 0.42.0; g_c is his car (handle_ped) */
    if (sscanf_s(m, " %16s %f %d", hex, (unsigned)sizeof hex, &back, &door) != 3 || strlen(hex) != 16) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0 || !(back >= 2.0f && back <= 12.0f) || door < -1 || door > 31) return;
    if (!x_on(X_CAR) || g_car.wait > 0 || g_car.look > 0) return;
    /* 0.59.0 ("he spawns WAY too late"): the Cook's van is asked for while his own model still
     * loads (his spot is known from "COOK S" on), not one ask (1.5 s) after he stands there. */
    if (!(g_for_cook && who->wait > 0)                                   /* 0.59.0 */
        && (who->ent == 0 || !ped_live(who->ent, who->ent_id))) return;  /* the Plug (or the Cook) first */
    if (car_live()) {
        /* Still at its spot? If you drove off with it, it is yours: another one comes. */
        float dx, dy;
        if (!car_coords(g_car.handle, at)) return;
        dx = at[0] - g_car.pos[0];
        dy = at[1] - g_car.pos[1];
        if (dx * dx + dy * dy < 25.0f * 25.0f) return;
        logf_("car: it is no longer at %s; another one is made", g_for_cook ? "the Cook's" : "the Plug's");
        g_car.ent = 0;
    }
    if (g_car.failures >= 3) {
        if (!g_car.told) { g_car.told = true; logf_("car: not made this session"); }
        return;
    }
    g_car.model = model;
    g_car.door = door;
    car_spot(who->pos, who->heading, back, g_car.pos, &g_car.heading);
    car_ask();
}

/* ---- Hand-overs ----
 * "H <your ped's handle> [way]": the ped hands something over to you, with the game's own
 * hand-over (TASK::_HANDOVER_ITEM_TO_PED; way 2 and 3 are its two kinds without a set item,
 * 1 hands over what he holds). The customer stands a moment longer for it before he walks
 * off; the Plug is told to stand still again afterwards. */
/* Way 9 = each hand-over the next of these, to find out in the game which one shows. */
static const int g_hand_ways[4] = { 4, 5, 3, 1 };
static int g_hand_n;
static int hand_way(int asked, int n) { return asked == 9 ? g_hand_ways[n % 4] : asked; }
typedef int (*FnHandReason)(uint64_t giver, uint64_t receiver);

/* Ways: 1 to 3 the game's item hand-over (1 what he holds, 2 an item of his, 3 its other kind),
 * 4 the hand-over the game's own scripts use (queued), 5 the same given at once, 9 see above. */
static void ped_handover(Slot *s, const char *m) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t you[2] = { 0, 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint8_t form[0x60];
    uint64_t your_ent = 0;
    int asked = 2, way, to_you = -1, to_him = -1;
    bool ok;
    if (!x_on(X_HAND) || s->ent == 0 || s->handle[0] == 0 || s->riding || !ped_live(s->ent, s->ent_id)) return;
    if (m[0] != ' ' || !hex_handle(m + 1, you) || you[0] == 0) return;
    if (m[33] == ' ' && sscanf_s(m + 34, "%d", &asked) != 1) return;
    if (!((asked >= 1 && asked <= 5) || asked == 9)) return;
    way = hand_way(asked, g_hand_n++);
    x_begin(X_HAND);
    /* What the game thinks of it, both ways round (1 = fine). Only for the log. */
    __try {
        your_ent = ((FnHandleToEntity)(g_base + RVA_FN_HANDLE_TO_ENTITY))(you);
        if (your_ent > 0x10000) {
            to_you = ((FnHandReason)(g_base + RVA_FN_HANDOVER_REASON))(s->ent, your_ent);
            to_him = ((FnHandReason)(g_base + RVA_FN_HANDOVER_REASON))(your_ent, s->ent);
        }
    } __except (EXCEPTION_EXECUTE_HANDLER) { to_you = to_him = -2; }
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    if (way <= 3) {
        args[2] = you[0];
        args[3] = you[1];
        args[4] = (uint64_t)(uint32_t)way;
        ok = native_run(RVA_NAT_HANDOVER, args, NULL);
    } else {
        memset(form, 0, sizeof form);
        *(uint32_t *)(form + 0x00) = way == 5 ? 2u : 0u;        /* 2 = given at once, not queued */
        memcpy(form + 0x10, you, 16);                           /* towards you */
        *(int32_t *)(form + 0x34) = 2;                          /* the target is an entity */
        args[2] = (uint64_t)(uintptr_t)form;
        ok = native_run(RVA_NAT_TASK_HANDOVER, args, ret);
    }
    if (!ok) { x_fault(X_HAND, "starting a hand-over"); return; }
    logf_("%s: hand-over number %d, way %d%s (the game's word on him handing to you: %x, on you handing to him: %x; 1 = fine)",
          s->who, g_hand_n, way, way > 3 ? ((ret[0] & 0xff) ? ", taken" : ", not taken") : "", (unsigned)to_you, (unsigned)to_him);
    if (s->customer) g_hold = 110; else g_restill = 260;
}

/* Once a tick: the customer's walk-off that waited for the hand-over, and the Plug standing still again. */
static void handover_step(void) {
    if (g_state != 1) return;
    if (g_hold > 0 && --g_hold == 0 && g_walk_due) cust_walk();
    if (g_restill > 0 && --g_restill == 0 && g_plug.handle[0] != 0 && ped_live(g_plug.ent, g_plug.ent_id)) {
        ped_native(&g_plug, RVA_NAT_STAND_STILL, (uint64_t)(uint32_t)-1, 0, NULL);
        ped_native(&g_plug, RVA_NAT_KEEP_TASK, 1, 0, NULL);
    }
}


/* ==== 0.12.0: trouble at the drop-off =====================================================
 * "PEOPLE TRYING TO ROB YOU at gunpoint and enemy gangsters that try and kill you".
 * Now and then (the chances come from drug_orders.luau: "drug_dealer: RISK <robber %> <gang %>
 * <gang size> <cash %>") an order is not what it seems:
 *   a stick-up   the customer is a robber. When you are close he draws and holds you up. Stay
 *                with him six seconds and he takes the order's drugs (the script's part) and a
 *                share of the cash you carry, and walks off. Aim at him, shoot, hurt him or
 *                run and he fights.
 *   a trap       no customer: up to three armed rival dealers stand at the drop-off and come
 *                for you when you are near. It ends when they are dead or you are far away.
 * The scripts learn how it stands from key codes the plugin holds "down": 0x92 he holds you
 * up, 0x93 he fights, 0x91 the gang fights, 0x94 he robbed you, 0x90 they are dead or you got
 * away (the last two for three seconds).
 * No sale while the trouble lasts: the drop-off script (which is not changed for this: it has
 * no memory to spare) is not told that Y is down, gets no press of the lock-on prompt, and a
 * hand-over asked for through the menu is not paid.
 * A ped is armed with one of the game's weapon sets ("loadouts"): the game has no command a
 * plugin can use to hand a ped one gun. The set is looked for in the game's own table (one
 * that holds a pistol this plugin knows), then the game's default set and two named ones are
 * tried. If none arms him he still attacks, with his fists; vise.log says what happened.
 * None of this could be tried without the game: it has the guard the other extras have. */
#define RVA_NAT_PLAYER_PED       0x04504480ull   /* PLAYER::PLAYER_PED_ID() -> handle */
#define RVA_NAT_GIVE_LOADOUT     0x04a87ea0ull   /* WEAPON::_GIVE_WEAPON_COLLECTION_TO_PED(ped, set, reason) */
#define RVA_NAT_BEST_WEAPON      0x04a821a0ull   /* WEAPON::GET_BEST_PED_WEAPON(ped, 0, 0) -> weapon */
#define RVA_NAT_CURRENT_WEAPON   0x04a8eca0ull   /* WEAPON::SET_CURRENT_PED_WEAPON(ped, weapon, now, 0, 0, 0, 4) */
#define RVA_NAT_CLEAR_TASKS      0x044bd630ull   /* TASK::CLEAR_PED_TASKS(ped, 0) */
#define RVA_NAT_COMBAT_PED       0x044c4990ull   /* TASK::TASK_COMBAT_PED(ped, target, 0, 16, 0, 0) */
#define RVA_NAT_AIM_AT           0x044c6340ull   /* TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY(ped, to, at, pace, near, 0, 0, 0) */
#define RVA_NAT_ACCURACY         0x04bd78e0ull   /* PED::SET_PED_ACCURACY(ped, percent) */
#define RVA_NAT_COMBAT_ATTR      0x03cd7a40ull   /* PED::SET_PED_COMBAT_ATTRIBUTES(ped, number, on) */
#define RVA_NAT_ENTITY_HEALTH    0x03c09f50ull   /* ENTITY::GET_ENTITY_HEALTH(entity) -> number */
#define RVA_NAT_ENTITY_DEAD      0x03c0ddb0ull   /* ENTITY::IS_ENTITY_DEAD(entity) -> bool */
#define RVA_NAT_KNOCKED_OUT      0x04bdce60ull   /* PED::WAS_PED_KNOCKED_OUT(ped) -> bool */
#define RVA_NAT_DOWNED           0x04bcf0d0ull   /* PED::_IN_DOWNED_MOTION_STATE(ped) -> bool */
#define RVA_NAT_RAGDOLL          0x04bd1410ull   /* PED::IS_PED_RAGDOLL(ped) -> bool */
#define RVA_NAT_FREE_AIMING_AT   0x045030c0ull   /* PLAYER::IS_PLAYER_FREE_AIMING_AT_ENTITY(player 0, entity) -> bool */
#define RVA_NAT_PED_SHOOTING     0x04bd1930ull   /* PED::IS_PED_SHOOTING(ped) -> bool */
#define RVA_NAT_WIELDED          0x04a87d80ull   /* WEAPON::_GET_WIELDED_PED_WEAPON(ped, 0) -> the weapon in his hand */
#define RVA_NAT_IS_ARMED         0x04a89230ull   /* WEAPON::IS_PED_ARMED(ped, kinds) -> bool */
#define RVA_NAT_GUN_FILES        0x044c0360ull   /* WEAPON::_HAS_WEAPON_ASSETS_LOADED_FOR_PED(ped, weapon) -> bool */
#define RVA_NAT_WEAPON_VISIBLE   0x04a90a10ull   /* WEAPON::SET_PED_CURRENT_WEAPON_VISIBLE(ped, on, 0, 0) */
#define RVA_NAT_DRAW_WEAPONS     0x04a8f1c0ull   /* WEAPON::_SET_DRAW_WEAPONS_FOR_PED(ped, weapon, other): 0.17.3, the weapon
                                                    * the ped's own weapon update draws (ped comp +0x13c; read at 0x1a4c01f, which
                                                    * then finds it in his inventory and equips it); the game's scripts call it
                                                    * right after _GIVE_WEAPON_COLLECTION_TO_PED */
#define RVA_NAT_CONCEAL          0x04a7fe90ull   /* WEAPON::_CONCEAL_PED_WEAPON(ped, on) */
#define RVA_NAT_HELD_WEAPON      0x04a82950ull   /* WEAPON::GET_CURRENT_PED_WEAPON(ped, out*, slot 0, 0) -> bool: the weapon in his hand */
#define RVA_NAT_AMMO_ALL         0x04a90bd0ull   /* WEAPON::_SET_PED_INVENTORY_INFINITE_AMMO(ped, on) */
#define RVA_NAT_AMMO_CLIP        0x04a90c30ull   /* WEAPON::SET_PED_INFINITE_AMMO_CLIP(ped, on) */
#define RVA_LOADOUTS             0x0aa552a8ull   /* -> the weapon sets, 24 bytes each: name hash, +8 -> item pointers, +0x10 their count */
#define RVA_LOADOUT_COUNT        0x0aa552b0ull   /* how many (16 bits) */
#define HASH_UNARMED             0x5595784Fu
#define LOADOUT_REASON           0x066532DDu     /* "loadout" */

enum { RISK_NONE = 0, RISK_ROB = 1, RISK_GANG = 2 };
/* 0.16.0 ("if they rob you they take all your drugs and if you dont do anything they rob you
 * and start shooting", "if you kill them after they rob you and loot them you get your drugs
 * back", "if you get robbed by a group they are armed aswell and do the same thing"):
 * R_AFTER they have robbed you and shoot; R_LOOT they are dead and their bodies hold your drugs. */
enum { R_WAIT = 0, R_HOLD = 1, R_FIGHT = 2, R_DONE = 3, R_AFTER = 4, R_LOOT = 5 };
#define VK_RISK_OVER    0x90
#define VK_RISK_GANG    0x91
#define VK_RISK_HOLD    0x92
#define VK_RISK_FIGHT   0x93
#define VK_RISK_ROBBED  0x94
#define VK_CREW_OVER    0x8D    /* 0.13.0: a customer's guards were fighting you, and that is over */
#define VK_CREW_FIGHT   0x8E    /* they are fighting you */
#define VK_GANG_FIGHT   0x8F    /* 0.16.0: the gang shoots (0x91 is now: the gang holds you up) */
#define VK_RISK_GONE    0x89    /* those who robbed you got away, or you left their bodies: the drugs are gone */
#define VK_RISK_NEW     0x8A    /* held all the time: this plugin does the robbery of 0.16.0 */
#define VK_RISK_DOWN    0x8B    /* those who robbed you are dead: go to a body */
#define VK_RISK_LOOT    0x8C    /* you are at a body: the drugs are yours again */
#define VK_PAY_ALIVE    0x86    /* 0.17.9: held all the time: this plugin takes payments ("INV P") */
#define VK_RISK_ORDER   0x87    /* 0.17.6: held while the order under way is a stick-up or a trap: he waits, not called to your car */
#define RVA_NAT_GIVE_OPTS    0x04a87f20ull   /* 0.17.6: WEAPON::_GIVE_WEAPON_TO_PED_WITH_OPTIONS (VI_GIVE_ITEM_TO_PED_ASYNC) */
#define RVA_NAT_GIVE_LOADOUT2 0x04a87e00ull  /* 0.17.6: WEAPON::GIVE_LOADOUT_TO_PED(ped, set, reason, cancel, type) */
#define LOOT_NEAR       2.5f    /* metres from a body (2.2 before 0.17.2) */
#define LOOT_FAR        150.0f  /* further from every body than this and you have left them */
#define LOOT_LOOKS      5200    /* looks the bodies wait: about ten minutes */
#define HOLD_STEPS      52      /* the hold-up, in looks (five ticks each): about six seconds */
#define HOLD_GRACE      17      /* looks before aiming at him counts: about two seconds */

static struct { int rob, gang, size, cash; } g_rset;   /* all 0 until a script says otherwise */
static int      g_risk_mode, g_risk_state;
static bool     g_risk_rolled;
static int      g_risk_left, g_risk_grace, g_risk_health, g_risk_misses, g_risk_looks;
static bool     g_risk_called;      /* the script sent him to your car: he comes, gun out */
static bool     g_risk_bolt;        /* the order was called off in the middle of the hold-up */
static bool     g_risk_guarded;     /* the first look of this session has its note */
static float    g_risk_run2;        /* further from him than this (squared) and you ran */
static int      g_risk_key, g_risk_key_ticks;           /* the key code held, and for how long (0 = while it lasts) */
static float    g_risk_spot[3];
static uint32_t g_rand;
static int      g_gang_n;
static float    g_body[MAX_FOES][3];    /* where each of them was last seen alive (the robber is number 0) */
static bool     g_body_on[MAX_FOES];
static int      g_loot_looks, g_hold_looks, g_arm_tries;
static int      g_early_tries, g_early_looks;   /* 0.17.1: arming the robber before the hold-up */
static bool     g_rob_down;                     /* 0.17.2: the robber was down at the last look */
static bool     g_foe_asked[MAX_FOES], g_foe_ready[MAX_FOES];
static int      g_foe_health[MAX_FOES];
static uint32_t g_gun_set;
static bool     g_sets_looked;
/* Street gang peds of the game's. One it does not know is simply not made. */
static const uint64_t g_gang_models[4] = {
    0x206af37d527cb3e0ull,      /* g_m_m_fap_01 */
    0x738d7dea1347ccc9ull,      /* g_m_m_m7mara_00 */
    0x724abb11bf7f968full,      /* g_m_m_cashcity_00 */
    0x43824ac80c07459eull,      /* ie_gange_m_00 */
};
static const uint32_t g_pistols[4] = { 0x5875B5DCu, 0x362C337Eu, 0x63701876u, 0xA0F6D6A7u };
/* 0.17.5: the guards carry AKs ("the guards ... dont have aks like i wanted"): Kozlov KZ-59 (the
 * AKM), Kozlov Hind, Zhang Wu Type 9, the plain Assault Rifle (names from menyooStuff\names.json). */
static const uint32_t g_rifles[4] = { 0x5DD5E66Du, 0x01B42DD9u, 0x817F229Bu, 0xA13BCF8Eu };
static uint32_t g_rifle_set;            /* the smallest weapon set that holds one of them */
static uint32_t g_rifle_in_set;         /* which one */
static bool     g_arm_rifle;            /* foe_arm is arming a guard */

/* 0.13.0: a big order's customer has guards with him and a car behind them, its boot open.
 * "CREW n" from drug_orders.luau, when an order is taken: n guards (0 = none). They are made
 * in the gangsters' places (a trap has no guards) and stand, armed, as long as nobody is hurt.
 * Hurt one of them or the customer, or fight a customer who robs you, and they go for you. */
static int      g_crew_want;            /* guards for the order taken last */
static int      g_crew_n;               /* guards of the order under way */
static int      g_crew_state;           /* 0 = none, 1 = they stand, 2 = they fight */
static bool     g_crew_car_asked;       /* their car was asked for this order */
static int      g_crew_car_done;        /* the order is over: ticks since (0 = it is not, or the car is dealt with) */
static int      g_crew_cust_health;
static const char *const g_gang_who[MAX_FOES] = { "gangster 1", "gangster 2", "gangster 3" };
static const char *const g_crew_who[MAX_FOES] = { "guard 1", "guard 2", "guard 3" };
static const uint64_t g_crew_models[4] = {
    0x60ef4825ce79bdfeull,      /* Mafia Enforcer */
    0xb8728e14ed8561c8ull,      /* Mafia Enforcer, another */
    0x3b0b638338d40714ull,      /* s_m_x_aa_bouncerlow_00, a club's bouncer */
    0x89ea2441b3e2733eull,      /* Mafia Enforcer, a third */
};
static const uint64_t g_crew_cars[4] = {
    0x40992ee4e6b8203dull,      /* Gallivanter Baller ST-D */
    0xac66da55bed1eb5full,      /* Gallivanter Baller */
    0xeaa63c6e490a96d5ull,      /* Declasse Granger 3600LX */
    0xe10ec77986103679ull,      /* Albany Cavalcade XL */
};
#define CREW_CAR_BACK   6.0f    /* metres behind the customer */
#define CREW_CAR_DOOR   5       /* the boot (the highest door the car has, if it has no 5) */

static uint32_t risk_rand(void) {
    if (g_rand == 0) g_rand = (uint32_t)GetTickCount64() * 2654435761u + 1u;
    g_rand = g_rand * 1664525u + 1013904223u;
    return g_rand >> 8;
}
/* What an order is, for a number from 0 to 99. */
static int risk_pick(int roll, int rob, int gang) {
    return roll < rob ? RISK_ROB : roll < rob + gang ? RISK_GANG : RISK_NONE;
}
static void risk_key(int key, int ticks) { g_risk_key = key; g_risk_key_ticks = ticks; }

/* "RISK <robber %> <gang %> <gang size> <cash %>" from drug_orders.luau. */
static void risk_settings(const char *m) {
    int rob = 0, gang = 0, size = 0, cash = 0;
    if (sscanf_s(m, " %d %d %d %d", &rob, &gang, &size, &cash) != 4) return;
    if (rob < 0 || rob > 100 || gang < 0 || gang > 100 || size < 1 || size > MAX_FOES || cash < 0 || cash > 100) return;
    if (rob + gang > 100) gang = 100 - rob;
    if (rob == g_rset.rob && gang == g_rset.gang && size == g_rset.size && cash == g_rset.cash) return;
    g_rset.rob = rob; g_rset.gang = gang; g_rset.size = size; g_rset.cash = cash;
    logf_("risk: of 100 orders %d are stick-ups and %d a rival gang's trap (%d of them); a robber takes %d%% of the cash you carry",
          rob, gang, size, cash);
}

static bool you_handle(uint64_t *h2) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (!native_run(RVA_NAT_PLAYER_PED, args, ret)) return false;
    h2[0] = ret[0];
    h2[1] = ret[1];
    return h2[0] != 0;
}
static bool ped_dead(const Slot *s) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (!ped_live(s->ent, s->ent_id)) return true;
    return s->handle[0] != 0 && ped_native(s, RVA_NAT_ENTITY_DEAD, 0, 0, ret) && (ret[0] & 0xff) != 0;
}
static int ped_health(const Slot *s) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (s->handle[0] == 0 || !ped_native(s, RVA_NAT_ENTITY_HEALTH, 0, 0, ret)) return -1;
    return (int)(int32_t)ret[0];
}
/* 0.17.2 ("when i beat him up and vanilla loot him i get no drugs back"): beaten with fists a ped
 * is knocked out or knocked over, not dead. The same three looks as harder_fists.luau. */
static bool ped_down(const Slot *s) {
    static const uint64_t rvas[3] = { RVA_NAT_KNOCKED_OUT, RVA_NAT_DOWNED, RVA_NAT_RAGDOLL };
    int i;
    if (s->handle[0] == 0) return false;
    for (i = 0; i < 3; i++) {
        __declspec(align(16)) uint64_t ret[4] = { 0 };
        if (ped_native(s, rvas[i], 0, 0, ret) && (ret[0] & 0xff) != 0) return true;
    }
    return false;
}
/* 0.32.0 ("make it so ... it actually waits for ... vanilla looting", "allow looting unconsious
 * enemies"): the game's own looting, done on a body or on one knocked out, sets the entity's
 * "fully looted" flag (ENTITY::_IS_ENTITY_FULLY_LOOTED; seen working on a dead dealer). */
#define RVA_NAT_LOOTED_FLAG 0x03c0de70ull
/* 0.47.4 ("they shouldnt have to be dead either just kod"): on the ground and out, not just
 * stumbling: in the downed state, or knocked out and in ragdoll. */
static bool ped_out(const Slot *s) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (s->handle[0] == 0) return false;
    if (ped_native(s, RVA_NAT_DOWNED, 0, 0, ret) && (ret[0] & 0xff) != 0) return true;
    memset(ret, 0, sizeof ret);
    if (!ped_native(s, RVA_NAT_KNOCKED_OUT, 0, 0, ret) || (ret[0] & 0xff) == 0) return false;
    memset(ret, 0, sizeof ret);
    return ped_native(s, RVA_NAT_RAGDOLL, 0, 0, ret) && (ret[0] & 0xff) != 0;
}
static bool ped_looted(const Slot *s) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    return s->handle[0] != 0 && ped_native(s, RVA_NAT_LOOTED_FLAG, 0, 0, ret) && (ret[0] & 0xff) != 0;
}
static bool you_aim_at(const Slot *s) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    args[1] = s->handle[0];
    args[2] = s->handle[1];
    return native_run(RVA_NAT_FREE_AIMING_AT, args, ret) && (ret[0] & 0xff) != 0;
}
static bool you_shoot(const uint64_t *you) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    return handle_native(you, RVA_NAT_PED_SHOOTING, 0, 0, ret) && (ret[0] & 0xff) != 0;
}

/* Is that name one of the game's weapon sets? With `look`, also: which set holds a pistol
 * (the smallest such set), into g_gun_set. */
static bool set_known(uint32_t name, bool look) {
    uint64_t table = rd64(g_base + RVA_LOADOUTS);
    uint32_t count = rd32(g_base + RVA_LOADOUT_COUNT) & 0xffff, i, j, k, best_items = 0xffff, rifle_items = 0xffff;
    bool known = false;
    if (table < 0x10000 || count == 0 || count > 4000) {
        if (look) logf_("risk: the game's weapon sets were not found");
        return false;
    }
    for (i = 0; i < count; i++) {
        struct { uint32_t name, pad; uint64_t items; uint16_t n; } e;
        if (!rd(table + (uint64_t)i * 24, &e, 18)) break;
        if (e.name == name) known = true;
        if (!look || e.n == 0 || e.n > 64 || e.items < 0x10000) continue;
        for (j = 0; j < e.n && e.n < rifle_items; j++) {
            uint32_t words[16];
            uint64_t item = rd64(e.items + (uint64_t)j * 8);
            int r;
            if (item < 0x10000 || !rd(item, words, sizeof words)) continue;
            for (k = 0; k < 16; k++)
                for (r = 0; r < 4; r++)
                    if (words[k] == g_rifles[r] && e.n < rifle_items) { g_rifle_set = e.name; g_rifle_in_set = g_rifles[r]; rifle_items = e.n; }
        }
        if (e.n >= best_items) continue;
        for (j = 0; j < e.n; j++) {
            uint32_t words[16];
            uint64_t item = rd64(e.items + (uint64_t)j * 8);
            bool pistol = false;
            if (item < 0x10000 || !rd(item, words, sizeof words)) continue;
            for (k = 0; k < 16 && !pistol; k++)
                pistol = words[k] == g_pistols[0] || words[k] == g_pistols[1] || words[k] == g_pistols[2] || words[k] == g_pistols[3];
            if (pistol) { g_gun_set = e.name; best_items = e.n; break; }
        }
    }
    if (look) {
        if (g_gun_set) logf_("risk: the game has %u weapon sets; set %08x holds a pistol (%u things in it)", count, g_gun_set, best_items);
        else logf_("risk: the game has %u weapon sets; none holds a pistol this plugin knows", count);
        if (g_rifle_set) logf_("risk: set %08x holds an AK (%08x; %u things in it): the guards get it", g_rifle_set, g_rifle_in_set, rifle_items);
        else logf_("risk: no weapon set holds an AK this plugin knows: the guards get it put in their hands directly");
    }
    return known;
}

/* The weapon he was given goes into his hand. 0.17.2, read from the game's code: with cell 6 at
 * 0 the game first runs a can-he-equip-it test and, if it fails, drops the request without a
 * word (nothing is loaded either: "files loaded: no" for good); cell 5 not 0 sets the weapon
 * on him at once instead of asking for it. `how`: 0 the plain way, 1 without the test, 2 also
 * at once. */
static bool foe_draw(Slot *s, int how) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = s->gun;
    args[3] = 1;                    /* in his hand now */
    args[5] = how >= 2;
    args[6] = how >= 1;
    args[7] = 4;
    s->gun_how = how;
    if (!native_run(RVA_NAT_CURRENT_WEAPON, args, NULL)) { x_fault(X_RISK, "putting the weapon in his hand"); return false; }
    return true;
}

/* What he holds in his hand (the unarmed hash when nothing). */
static bool foe_held(const Slot *s, uint32_t *held) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t out[2] = { 0, 0 };
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = (uint64_t)(uintptr_t)out;
    *held = 0;
    if (!native_run(RVA_NAT_HELD_WEAPON, args, ret)) return false;
    *held = (uint32_t)out[0];
    return true;
}

/* 0.17.8 ("the robbers have no guns now"): the firearms this plugin knows by name (names.json):
 * pistols first, then the rest. A robber or gangster never "arms" with anything else (the game
 * named a knife for one), and gets your own kind of gun when you carry one of these: the one
 * time a robber's gun came out, nothing new had been called, so the gun's files were most
 * likely in memory already, as those of the guns you carry are. */
static const uint32_t g_firearms[] = {
    0x5875B5DCu, 0x58A6DAA2u, 0x362C337Eu, 0xB46F4EFEu, 0x63701876u, 0x63900E61u, 0xA0F6D6A7u, 0xB0942FB7u, 0x3B209582u, 0x7F0243FEu,
    0x5DD5E66Du, 0x01B42DD9u, 0x817F229Bu, 0xA13BCF8Eu, 0xE33BF980u, 0x298D4E30u, 0x62315124u, 0x3DB03763u, 0xC4E9D4EDu, 0x9B877501u,
    0xEDDA1BF8u, 0xACBF3E81u, 0x78F78BADu, 0x42A2194Au };
static bool is_firearm(uint32_t w) {
    size_t i;
    for (i = 0; i < sizeof g_firearms / sizeof g_firearms[0]; i++) if (g_firearms[i] == w) return true;
    return false;
}
static bool is_guard(const Slot *s) { return s->who != NULL && s->who[0] == 'g' && s->who[1] == 'u'; }
/* What you hold and what the game calls your best weapon; a firearm of yours for him, or 0. */
static uint32_t your_gun(const Slot *s, const uint64_t *you) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t out[2] = { 0, 0 };
    uint32_t held = 0, best = 0;
    if (you == NULL || you[0] == 0) return 0;
    args[0] = you[0];
    args[1] = you[1];
    args[2] = (uint64_t)(uintptr_t)out;
    if (native_run(RVA_NAT_HELD_WEAPON, args, ret)) held = (uint32_t)out[0];
    ret[0] = 0;
    if (handle_native(you, RVA_NAT_BEST_WEAPON, 0, 0, ret)) best = (uint32_t)ret[0];
    logf_("%s: you hold %08x, your best weapon is %08x; his is %08x", s->who, held, best, s->gun);
    return is_firearm(held) ? held : is_firearm(best) ? best : 0;
}

static bool foe_probe(Slot *s, const char *when);
static void foe_add_gun(Slot *s, int attempt);
/* 0.23.2 ("Yes, fix guns"): what the game's log of 0.23.0 showed, read against the game's code.
 *  - A weapon a ped has is in his inventory's weapon list (inventory +0x190); that is where
 *    SET_CURRENT_PED_WEAPON looks (0x1aeea70), and WEAPON::HAS_PED_GOT_WEAPON asks the same
 *    lookup. The "weapon store" the plugin read since 0.17.4 (component +0x50) is another
 *    table, the weapon FILES of a ped, so "his gun is NOT there" proved nothing.
 *  - Because of that line the plugin swapped his gun for your kind of gun a quarter second
 *    after arming him (0.17.8), a gun he does not have: every draw after that asked for a
 *    weapon that is not his, and the game does nothing then, silently.
 *  - foe_arm gave up to four weapon sets in one go when the first did not show at once; each
 *    set takes the weapons of the one before away again.
 * Now: one set, then HAS_PED_GOT_WEAPON each look; the next set only after a second without a
 * gun of his own; whatever firearm he has is the one drawn; your kind of gun and the plain
 * inventory add only when no set gave him anything. */
#define RVA_NAT_HAS_WEAPON   0x04a881d0ull   /* WEAPON::HAS_PED_GOT_WEAPON(ped, weapon, 0, 0) -> bool */

/* A fault in one of the calls below, this session (the switch may be off for other reasons). */
static bool arm_faulted(void) { return (g_x_session & X_RISK) != 0; }

static bool foe_has(const Slot *s, uint32_t gun) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    static bool asked;
    if (gun == 0 || gun == HASH_UNARMED || s->handle[0] == 0) return false;
    if (!asked) { asked = true; x_begin(X_RISK); }      /* the first time this one is asked */
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = gun;
    if (!native_run(RVA_NAT_HAS_WEAPON, args, ret)) { x_fault(X_RISK, "asking whether a ped has a weapon"); return false; }
    return (ret[0] & 0xff) != 0;
}

/* A gun: one this plugin knows by name, or what the game itself calls a gun. */
#define RVA_NAT_IS_GUN       0x04a8ae30ull   /* WEAPON::IS_WEAPON_A_GUN(weapon) -> bool */
static bool is_gun(uint32_t w) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (w == 0 || w == HASH_UNARMED) return false;
    if (is_firearm(w)) return true;
    args[0] = w;
    return native_run(RVA_NAT_IS_GUN, args, ret) && (ret[0] & 0xff) != 0;
}

/* A firearm that is really his: the one asked about, the game's best weapon for him, and (all)
 * every firearm this plugin knows. 0 = none. */
static uint32_t foe_owned(Slot *s, uint32_t first, bool all) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint32_t best = 0;
    size_t i;
    if (foe_has(s, first)) return first;
    if (ped_native(s, RVA_NAT_BEST_WEAPON, 0, 0, ret)) best = (uint32_t)ret[0];
    if (best != first && is_gun(best) && foe_has(s, best)) return best;
    for (i = 0; all && i < sizeof g_firearms / sizeof g_firearms[0]; i++)
        if (g_firearms[i] != first && g_firearms[i] != best && foe_has(s, g_firearms[i])) return g_firearms[i];
    return 0;
}

static bool foe_give_set(Slot *s, uint32_t set) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = set;
    args[3] = LOADOUT_REASON;
    if (!native_run(RVA_NAT_GIVE_LOADOUT, args, NULL)) { x_fault(X_RISK, "arming a ped"); return false; }
    return true;
}

static bool foe_choose(Slot *s) {
    if (!ped_native(s, RVA_NAT_DRAW_WEAPONS, s->gun, 0, NULL)) { x_fault(X_RISK, "choosing a ped's weapon"); return false; }
    return true;
}

/* Gives him a gun: one weapon set. foe_stock looks each look whether it is his, and goes on to
 * the next way if not; foe_gun_keep puts it in his hand. */
static bool foe_arm(Slot *s) {
    bool rifle = g_arm_rifle;
    uint32_t own;
    int n = 0;
    s->gun = 0;
    if (s->handle[0] == 0) return false;
    if (!g_sets_looked) { g_sets_looked = true; set_known(0, true); }
    if (rifle && g_rifle_set) s->arm_sets[n++] = g_rifle_set;   /* 0.17.5: a guard: the AK's set first */
    /* 0.23.3: the police officer's set first. In the game (0.23.2, 11 Dec) it was the one set
     * that gave a gun the game calls his (the Klose K17) and that he then drew; the three
     * before it gave nothing, and by the time its turn came the fight was five seconds old. */
    if (set_known(0xADBC0C67u, false)) s->arm_sets[n++] = 0xADBC0C67u;  /* lo_police_officer */
    if (g_gun_set) s->arm_sets[n++] = g_gun_set;
    s->arm_sets[n++] = 0;                                       /* the game's default set */
    if (set_known(0xAFEF2A99u, false)) s->arm_sets[n++] = 0xAFEF2A99u;  /* loadout_default */
    s->arm_n = n;
    s->arm_at = 0;
    s->arm_looks = 0;
    s->arm_added = 0;
    s->arm_has = false;
    own = rifle && g_rifle_set ? 0 : foe_owned(s, 0, false);    /* a guard gets the AK's set even if he came armed */
    if (arm_faulted()) return false;
    if (own != 0) {
        s->arm_at = n;
        logf_("%s: he came armed (weapon %08x)", s->who, own);
    } else {
        if (!foe_give_set(s, s->arm_sets[0])) return false;
        s->arm_at = 1;
        own = foe_owned(s, rifle ? g_rifle_in_set : 0, false);
        if (arm_faulted()) return false;
        if (own != 0) logf_("%s: weapon set %08x given: he has the gun %08x", s->who, s->arm_sets[0], own);
        else logf_("%s: weapon set %08x given: no gun of his own yet, looked for again (%d sets to try)", s->who, s->arm_sets[0], n);
    }
    s->arm_has = own != 0;
    s->gun = own != 0 ? own : rifle ? (g_rifle_in_set ? g_rifle_in_set : g_rifles[0]) : g_pistols[0];
    s->gun_looks = 0;
    s->gun_seen = false;
    /* 0.17.3: the weapon his own weapon update draws */
    if (!foe_choose(s)) return false;
    /* The set may be the pistol alone, with no rounds: a ped does not draw an empty gun. */
    if (!ped_native(s, RVA_NAT_AMMO_ALL, 1, 0, NULL) || !ped_native(s, RVA_NAT_AMMO_CLIP, 1, 0, NULL)) {
        x_fault(X_RISK, "giving a ped ammunition");
        return false;
    }
    if (s->arm_has && !foe_draw(s, 0)) return false;
    return true;
}

/* Is the gun his? Once a look. If not: any other firearm he has is taken instead; after a
 * second without one the next weapon set is given; after the sets your kind of gun (or the
 * Klose K17, a guard: the AK) is put in his inventory the plain way, three tries. */
static bool foe_stock(Slot *s, const uint64_t *you) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint32_t own;
    if (s->gun == 0 || s->handle[0] == 0) return false;
    if (s->arm_has) {           /* looked at again every few seconds */
        if (++s->arm_looks % 24 != 0 || foe_has(s, s->gun)) return true;
        if (arm_faulted()) return false;
        logf_("%s: the gun %08x is not his any more", s->who, s->gun);
        s->arm_has = false;
        s->arm_looks = 0;
    }
    s->arm_looks++;
    own = foe_owned(s, s->gun, s->arm_looks % 4 == 0);
    if (arm_faulted()) return false;
    if (own != 0) {
        if (own != s->gun) logf_("%s: he has the gun %08x, not %08x: that one (look %d)", s->who, own, s->gun, s->arm_looks);
        else logf_("%s: the gun %08x is his now (look %d)", s->who, own, s->arm_looks);
        s->gun = own;
        s->arm_has = true;
        s->arm_looks = 0;
        s->gun_looks = 0;
        foe_probe(s, "the gun is his");
        return foe_choose(s);
    }
    if (s->arm_looks % 12 != 0) return false;       /* about a second and a half for each way */
    if (s->arm_at < s->arm_n) {
        uint32_t set = s->arm_sets[s->arm_at++];
        if (foe_give_set(s, set)) logf_("%s: still no gun of his own: weapon set %08x given (%d of %d)", s->who, set, s->arm_at, s->arm_n);
        return false;
    }
    if (s->arm_added < 3) {
        if (s->arm_added == 0) {
            uint32_t pick = is_guard(s) ? (g_rifle_in_set ? g_rifle_in_set : g_rifles[0]) : your_gun(s, you);
            if (pick == 0) pick = g_pistols[0];
            logf_("%s: no weapon set gave him a gun: %08x is put in his inventory instead", s->who, pick);
            s->gun = pick;
            if (!foe_choose(s)) return false;
        }
        foe_add_gun(s, s->arm_added++);
        return false;
    }
    if (s->arm_added == 3) {
        uint32_t best = 0;
        s->arm_added = 4;
        if (ped_native(s, RVA_NAT_BEST_WEAPON, 0, 0, ret)) best = (uint32_t)ret[0];
        logf_("%s: no way gave him a gun (the game's best weapon for him: %08x): he fights with what he has", s->who, best);
        foe_probe(s, "no gun");
    }
    return false;
}

/* He goes for you. */
static void foe_attack(Slot *s, const uint64_t *you) {
    static const int attrs[5][2] = { { 7, 1 }, { 8, 0 }, { 23, 1 }, { 17, 1 }, { 85, 0 } };  /* fight, never flee, also unarmed, chase, not fists first */
    __declspec(align(16)) uint64_t args[8] = { 0 };
    int i;
    bool ok = ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
    s->gun_seen = false;                /* his gun is looked for again: see foe_gun_keep */
    s->gun_looks = 0;
    for (i = 0; i < 5 && ok; i++) ok = ped_native(s, RVA_NAT_COMBAT_ATTR, (uint64_t)attrs[i][0], (uint64_t)attrs[i][1], NULL);
    ok = ok && ped_native(s, RVA_NAT_ACCURACY, 20, 0, NULL);
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = you[0];
    args[3] = you[1];
    args[5] = 16;
    ok = ok && native_run(RVA_NAT_COMBAT_PED, args, NULL) && ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
    if (!ok) x_fault(X_RISK, "sending a ped after you");
}

/* He points his gun at you and stays close. */
static void foe_aim(Slot *s, const uint64_t *you) {
    __declspec(align(16)) uint64_t args[12] = { 0 };
    bool ok;
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = you[0];
    args[3] = you[1];
    args[4] = you[0];
    args[5] = you[1];
    args[6] = float_bits(1.0f);     /* a walk */
    args[7] = float_bits(3.0f);     /* how near he comes */
    ok = native_run(RVA_NAT_AIM_AT, args, NULL) && ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
    if (!ok) x_fault(X_RISK, "making a ped aim at you");
}

/* 0.17.4: what his weapon store holds. The game's give routine (0x19b0140) gives only when the
 * ped's inventory (0x50ab0f0 on his entity id: +0x18) passes 0x4dd0a0; the weapons he carries
 * are a hash map at +0x50 (buckets) / +0x58 (count), entries { hash, ?, value +8, next +0x10 }
 * (looked up by 0x504440, as _HAS_WEAPON_ASSETS_LOADED_FOR_PED does). Logged; true when his
 * gun is in the map. */
typedef uint64_t (*FnWeaponComp)(uint32_t);
typedef bool (*FnInvReady)(uint64_t);
#define RVA_FN_WEAPON_COMP   0x050ab0f0ull
#define RVA_FN_INV_READY     0x004dd0a0ull
static bool foe_probe(Slot *s, const char *when) {
    uint64_t ent = 0, comp = 0, inv = 0, buckets = 0;
    uint32_t nb = 0, i;
    int ready = -1, n = 0;
    bool found = false;
    char list[160] = "";
    size_t used = 0;
    if (s->handle[0] == 0 || !call_entity(s->handle, &ent) || ent <= 0x10000) { logf_("%s: weapon store (%s): no entity", s->who, when); return false; }
    __try {
        comp = ((FnWeaponComp)(g_base + RVA_FN_WEAPON_COMP))(*(uint32_t *)(ent + OFF_PED_ENTITY_ID));
        if (comp > 0x10000) {
            inv = *(uint64_t *)(comp + 0x18);
            if (inv > 0x10000) ready = ((FnInvReady)(g_base + RVA_FN_INV_READY))(inv) ? 1 : 0;
            buckets = *(uint64_t *)(comp + 0x50);
            nb = *(uint32_t *)(comp + 0x58);
            for (i = 0; buckets > 0x10000 && i < nb && i < 512; i++) {
                uint64_t e = ((uint64_t *)buckets)[i];
                while (e > 0x10000 && n < 40) {
                    uint32_t h = *(uint32_t *)e;
                    n++;
                    if (h == s->gun) found = true;
                    if (used + 10 < sizeof list) { sprintf_s(list + used, sizeof list - used, " %08x", h); used += 9; }
                    e = *(uint64_t *)(e + 0x10);
                }
            }
        }
    }
    __except (EXCEPTION_EXECUTE_HANDLER) { logf_("%s: weapon store (%s): looking faulted", s->who, when); return false; }
    /* 0.23.2: this table (component +0x50) is the ped's weapon FILES, not his weapons */
    logf_("%s: weapon files (%s): component %s, inventory %s, ready %d, files for %d weapons:%s; for his gun %08x: %s",
          s->who, when, comp > 0x10000 ? "found" : "NONE", inv > 0x10000 ? "yes" : "NO", ready, n, n ? list : " none",
          s->gun, found ? "yes" : "no");
    return found;
}

/* 0.17.4: the gun put straight into his inventory as an item, as the drugs are put into
 * yours (0.17.3's draws all failed: the give had not put it among his weapons). */
/* 0.17.6 ("the robber still has no gun"): the game's scripts give weapons with
 * _GIVE_WEAPON_TO_PED_WITH_OPTIONS (231 calls in them); the plugin had only used the weapon-set
 * command, whose gun reached his item inventory but never his weapons. Read from the exe
 * (0x4a87f20 -> 0x192ce10 -> 0x192da80): cells 0-1 the ped, 2-7 an options block (+0x10 weapon,
 * +0x14 0, +0x18 ammo mode (1 = the number at +0x1c), +0x20/+0x24 0, +0x28 equip mode 0/1/2,
 * +0x2c the reason), cells 8-9 0. It answers a task number. Then GIVE_LOADOUT_TO_PED as well. */
#pragma warning(suppress: 4505)
static void foe_give_opts(Slot *s, int mode) {
    __declspec(align(16)) uint64_t args[12] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (s->gun == 0 || s->handle[0] == 0) return;
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[4] = s->gun;
    args[5] = 1ull | (250ull << 32);
    args[7] = (uint64_t)(mode & 3) | ((uint64_t)REASON_WEAPON_ADD << 32);
    if (!native_run(RVA_NAT_GIVE_OPTS, args, ret)) { logf_("%s: the game's give-with-options failed (fault)", s->who); return; }
    logf_("%s: the gun %08x given the scripts' way (equip mode %d): the game answered %llx", s->who, s->gun, mode,
          (unsigned long long)ret[0]);
}
static void foe_give_loadout2(Slot *s, uint32_t set) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (s->handle[0] == 0) return;
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = set;
    args[3] = LOADOUT_REASON;
    if (!native_run(RVA_NAT_GIVE_LOADOUT2, args, ret)) { logf_("%s: GIVE_LOADOUT_TO_PED failed (fault)", s->who); return; }
    logf_("%s: weapon set %08x given with GIVE_LOADOUT_TO_PED: the game answered %llx", s->who, set, (unsigned long long)ret[0]);
}

static uint32_t g_arm_rifle_set_for(const Slot *s) {
    return (g_rifle_set && s->gun == g_rifle_in_set) ? g_rifle_set : g_gun_set;
}
static void foe_add_gun(Slot *s, int attempt) {
    static const uint32_t reasons[] = { REASON_WEAPON_ADD, REASON_GIVE_LOADOUT, REASON_ADD_ITEM };
    uint8_t flags[16] = { 0 };
    uint64_t ent = 0, invs[3];
    uint32_t tx = 0;
    int n;
    if (s->gun == 0 || s->handle[0] == 0 || !call_entity(s->handle, &ent) || ent <= 0x10000) return;
    n = collect_inventories(ent, invs);
    if (n == 0) { logf_("%s: no inventory to put the gun in", s->who); return; }
    if (!call_add(invs[0], &tx, s->gun, 1, reasons[attempt % 3], flags)) { x_fault(X_RISK, "putting a gun in a ped's inventory"); return; }
    logf_("%s: the gun %08x put in his inventory (try %d): %s", s->who, s->gun, attempt + 1, tx_ok(tx) ? "accepted" : "refused");
}

/* The gun in his hand. 0.13.3 ("with the stickup they dont have guns") drew it again when
 * the game did not show it, but asked the wrong command what he held (one that names his best
 * weapon, drawn or not), so it never did. 0.13.11 ("when its a setup and theres rival dealers
 * they arent armed"): the game fetches a weapon's files after it is given, and a draw before
 * they are there does nothing. So, once a look, for everyone armed (robber, gangsters, guards):
 * what does he hold? If not the gun, then every fourth look, once the files are there (or after
 * five seconds anyway), it is drawn again. When it has been out for seven seconds he is left
 * alone; a fight starts the watch again. With `aim` he is told to aim again once it is out.
 * The log says what the game answered. */
static void foe_gun_keep(Slot *s, const uint64_t *you, bool aim) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint32_t held = 0;
    bool files;
    int how;
    if (s->gun == 0 || s->handle[0] == 0) return;
    if (s->gun_seen && s->gun_looks > 60) return;
    if (!foe_held(s, &held)) { x_fault(X_RISK, "looking at a ped's hand"); return; }
    if (held != s->gun && is_gun(held)) {           /* 0.23.2: whatever gun he took out himself */
        logf_("%s: he holds the gun %08x (not %08x): that is his gun now", s->who, held, s->gun);
        s->gun = held;
        s->arm_has = true;
        s->arm_looks = 0;
    }
    if (held == s->gun) {
        s->gun_looks++;
        if (!s->gun_seen) {
            s->gun_seen = true;
            logf_("%s: the gun %08x is in his hand (look %d, drawn %s)", s->who, s->gun, s->gun_looks,
                  s->gun_how == 0 ? "the plain way" : s->gun_how == 1 ? "without the game's test" : "at once");
            if (aim && s->gun_looks > 1) foe_aim(s, you);
            s->gun_looks = 0;
        }
        return;
    }
    if (s->gun_seen) {                  /* he put it away again */
        s->gun_seen = false;
        s->gun_looks = 0;
    }
    /* 0.23.2: nothing is drawn that is not his (the game does nothing then, and says nothing) */
    if (!foe_stock(s, you) || arm_faulted()) return;
    s->gun_looks++;
    if (s->gun_looks % 4 != 1) return;
    /* The plain way for a second, then without the game's test, then at once. */
    how = s->gun_looks <= 12 ? 0 : s->gun_looks <= 28 ? 1 : 2;
    files = ped_native(s, RVA_NAT_GUN_FILES, s->gun, 0, ret) && (ret[0] & 0xff) != 0;
    if (s->gun_looks <= 37 || s->gun_looks % 160 == 1)
        logf_("%s: the gun %08x is his but not in his hand (the game shows %08x there; the gun's files are loaded: %s): drawn %s",
              s->who, s->gun, held, files ? "yes" : "no", how == 0 ? "the plain way" : how == 1 ? "without the game's test" : "at once");
    if (!ped_native(s, RVA_NAT_WEAPON_VISIBLE, 1, 0, NULL)) { x_fault(X_RISK, "showing a ped's weapon"); return; }
    if (!foe_choose(s)) return;
    foe_draw(s, how);
}

/* The robber's share of the cash you carry. */
static void rob_take(const uint64_t *you) {
    Cash cash[MAX_CASH];
    int64_t total = 0, carried = 0, want, left;
    uint64_t ent = 0;
    int n, i;
    if (g_rset.cash <= 0 || !call_entity(you, &ent) || ent <= 0x10000) return;
    n = find_cash(ent, cash, &total);
    if (g_state != 1) return;
    n = carried_cash(cash, n, &carried);
    want = left = carried * g_rset.cash / 100;
    for (i = 0; i < n && left > 0; i++) {
        int64_t take = cash[i].value < left ? cash[i].value : left;
        if (take <= 0) continue;
        if (take_cash(&cash[i], take)) left -= take;
        else if (g_state != 1) return;
    }
    logf_("risk: the robber took $%lld of the $%lld you carried", (long long)(want - left), (long long)carried);
}

static void risk_over(const char *how) {
    g_risk_state = R_DONE;
    risk_key(VK_RISK_OVER, 130);
    logf_("risk: %s", how);
    if (!g_risk_rolled) g_risk_mode = RISK_NONE;
}
/* After a robbery: what they took is gone for good. */
static void risk_gone(const char *how) {
    g_risk_state = R_DONE;
    risk_key(VK_RISK_GONE, 130);
    logf_("risk: %s", how);
    if (!g_risk_rolled) g_risk_mode = RISK_NONE;
}
/* A short signal that is still being shown: the next order does not wipe it. */
static bool risk_key_stays(void) {
    return g_risk_key == VK_RISK_OVER || g_risk_key == VK_RISK_ROBBED || g_risk_key == VK_CREW_OVER
        || g_risk_key == VK_RISK_GONE || g_risk_key == VK_RISK_LOOT;
}
static bool risk_robbed(void) {
    return g_risk_mode != RISK_NONE && (g_risk_state == R_AFTER || g_risk_state == R_LOOT);
}
static void body_at(int i, const float *his) {
    g_body[i][0] = his[0]; g_body[i][1] = his[1]; g_body[i][2] = his[2];
    g_body_on[i] = true;
}

/* Every gangster leaves the stage: the living walk off, all are removed a while later. */
static void gang_leave(void) {
    int i;
    for (i = 0; i < MAX_FOES; i++) {
        Slot *s = g_foe[i];
        if (s->wait > 0) { s->wait = 0; slot_release_model(s); }
        if (s->ent != 0) slot_leave(s, !ped_dead(s));
    }
}

/* ---- 0.13.0: guards ---- */
/* "CREW <guards>" */
static void crew_settings(const char *m) {
    int n = 0;
    if (sscanf_s(m, " %d", &n) != 1 || n < 0 || n > MAX_FOES) return;
    if (n != g_crew_want) logf_("crew: the order taken now has %d guard%s", n, n == 1 ? "" : "s");
    g_crew_want = n;
}

/* Does the game know that model (a ped's or a vehicle's)? */
static bool model_known(uint64_t model) {
    uint32_t id = 0x3FFFFF;
    if (g_state != 1) return false;
    __try {
        ((FnModelId)(g_base + RVA_FN_MODEL_ID))(model, &id, 0);
        if ((id & 0x3FFFFF) == 0x3FFFFF) ((FnModelId)(g_base + RVA_FN_MODEL_ID))(model, &id, 1);
    } __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
    return (id & 0x3FFFFF) != 0x3FFFFF;
}

/* Their car once the order is over: removed when you are well away from it. If it is no longer
 * at its spot you took it, and it is yours. With `last` it is dealt with now, whatever: one
 * you still stand at is left where it is. True: there is nothing more to do about it. */
static bool crew_car_drop(bool last) {
    __declspec(align(16)) uint64_t you[2] = { 0, 0 };
    __declspec(align(16)) float at[4] = { 0, 0, 0, 0 }, mine[4] = { 0, 0, 0, 0 };
    bool done = last;
    g_c = &g_car_crew;
    if (g_car.wait > 0 || g_car.look > 0) {
        if (last) car_delete();                 /* not there yet: it is no longer waited for */
    } else if (!car_live()) done = true;
    else if (you_handle(you) && car_coords(you, mine) && car_coords(g_car.handle, at)) {
        float dx = at[0] - g_car.pos[0], dy = at[1] - g_car.pos[1], ex = mine[0] - at[0], ey = mine[1] - at[1];
        if (dx * dx + dy * dy > 25.0f * 25.0f) { logf_("crew: their car is no longer at its spot: it is yours"); done = true; }
        else if (ex * ex + ey * ey > 80.0f * 80.0f) { car_delete(); done = true; }
        else if (last) logf_("crew: their car is left where it stands");
    }
    if (done) {
        g_car.ent = 0;
        g_car.handle[0] = g_car.handle[1] = 0;
        g_car.door_due = 0;
    }
    g_c = &g_car_plug;
    return done;
}

/* An order's first sign of life at the drop-off: has this customer guards? (A trap has none.) */
static void crew_begin(int mode) {
    int i;
    if (g_crew_state == 2 && g_risk_key == VK_CREW_FIGHT) risk_key(0, 0);
    g_crew_state = 0;
    g_crew_n = 0;
    g_crew_car_asked = false;
    g_crew_cust_health = 0;
    if (g_crew_car_done > 0 || g_car_crew.ent != 0 || g_car_crew.wait > 0 || g_car_crew.look > 0) crew_car_drop(true);
    g_crew_car_done = 0;
    if (mode == RISK_GANG || g_crew_want <= 0 || !x_on(X_RISK) || g_cust.blocked) return;
    g_crew_n = g_crew_want;
    g_crew_state = 1;
    for (i = 0; i < MAX_FOES; i++) g_foe_asked[i] = g_foe_ready[i] = false;
    logf_("crew: this customer has %d guard%s with him", g_crew_n, g_crew_n == 1 ? "" : "s");
}

/* The guards, each asked for once: one at either side of the customer, a step back, and the
 * third between him and the car. (A heading is in degrees, 0 = north, turning left: "forward"
 * is (-sin, cos), "right" (cos, sin).) */
static void crew_place(int i, float x, float y, float heading, float *out2) {
    static const float side[MAX_FOES] = { 1.3f, -1.3f, 0.0f }, back[MAX_FOES] = { 0.0f, 0.0f, 2.4f };   /* 0.17.5: level with him, either side */
    float rad = heading * 0.01745329252f;
    out2[0] = x + cosf(rad) * side[i] + sinf(rad) * back[i];
    out2[1] = y + sinf(rad) * side[i] - cosf(rad) * back[i];
}
static void crew_spawn(float x, float y, float z, float heading) {
    uint32_t first = risk_rand();
    int i, k;
    for (i = 0; i < g_crew_n && i < MAX_FOES; i++) {
        uint64_t model = 0;
        float at[2];
        if (g_foe_asked[i]) continue;
        g_foe_asked[i] = true;
        for (k = 0; k < 8 && model == 0; k++) {
            uint64_t m = k < 4 ? g_crew_models[(first + (uint32_t)(i + k)) % 4] : g_gang_models[(first + (uint32_t)(i + k)) % 4];
            if (model_known(m)) model = m;
        }
        if (model == 0) { logf_("crew: the game knows none of the guards' models"); continue; }
        crew_place(i, x, y, heading, at);
        g_foe[i]->who = g_crew_who[i];
        slot_spawn(g_foe[i], at[0], at[1], z, heading, model);
    }
}

/* Their car, asked for once an order: behind the customer, its rear towards him. */
static void crew_car(float x, float y, float z, float heading) {
    float pos[3] = { x, y, z };
    uint32_t first = risk_rand();
    uint64_t model = 0;
    int k;
    if (!x_on(X_CAR)) return;
    for (k = 0; k < 4 && model == 0; k++)
        if (model_known(g_crew_cars[(first + (uint32_t)k) % 4])) model = g_crew_cars[(first + (uint32_t)k) % 4];
    if (model == 0) { logf_("crew: the game knows none of their cars"); return; }
    g_c = &g_car_crew;
    if (g_car.failures >= 3) {
        if (!g_car.told) { g_car.told = true; logf_("crew: their car is not made this session"); }
    } else if (g_car.wait <= 0 && g_car.look <= 0 && g_car.ent == 0) {
        g_car.model = model;
        g_car.door = CREW_CAR_DOOR;
        car_spot(pos, heading, CREW_CAR_BACK, g_car.pos, &g_car.heading);
        logf_("crew: their car is asked for");
        car_ask();
    }
    g_c = &g_car_plug;
}

/* The order is over as far as the scripts go: guards who only stood walk off; guards in a
 * fight see it through. Their car stays until you are away. */
static void crew_job_over(void) {
    if (g_crew_state == 1) {
        gang_leave();
        g_crew_state = 0;
        g_crew_n = 0;
        logf_("crew: the guards leave");
    }
    if (g_crew_car_done == 0 && (g_car_crew.ent != 0 || g_car_crew.wait > 0 || g_car_crew.look > 0)) g_crew_car_done = 1;
}

static void crew_over(const char *how) {
    g_crew_state = 0;
    g_crew_n = 0;
    risk_key(VK_CREW_OVER, 130);
    logf_("crew: %s", how);
}

/* Every fifth tick while there are guards. */
static void crew_step(const uint64_t *you, const float *at) {
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
    float near2 = 1e12f;
    int i, made = 0, alive = 0, coming = 0;
    const char *why = NULL;
    for (i = 0; i < MAX_FOES; i++) {
        Slot *s = g_foe[i];
        int health;
        if (s->wait > 0) coming++;
        if (s->ent == 0) continue;
        if (!ped_live(s->ent, s->ent_id)) {         /* the game took him away: gone, not killed */
            s->ent = 0;
            s->handle[0] = s->handle[1] = 0;
            continue;
        }
        made++;
        if (ped_dead(s)) continue;
        alive++;
        if (!g_foe_ready[i]) {
            if (s->handle[0] == 0) continue;
            g_foe_ready[i] = true;
            x_begin(X_RISK);
            g_arm_rifle = true;
            foe_arm(s);
            g_arm_rifle = false;
            g_foe_health[i] = ped_health(s);
            if (g_crew_state == 2 && x_on(X_RISK)) foe_attack(s, you);
            continue;
        }
        if (s->gun != 0) {
            if (s->gun_looks < 60 && g_x_guard < 60) x_begin(X_RISK);
            foe_gun_keep(s, you, false);
            if (!x_on(X_RISK)) return;
        }
        health = ped_health(s);
        if (health >= 0 && g_foe_health[i] > 0 && health < g_foe_health[i]) why = "you hurt a guard";
        if (car_coords(s->handle, his)) {
            float ex = at[0] - his[0], ey = at[1] - his[1];
            if (ex * ex + ey * ey < near2) near2 = ex * ex + ey * ey;
        }
    }
    if (!x_on(X_RISK)) return;
    if (g_crew_state == 1) {
        if (made > alive) why = "a guard is dead";
        if (why == NULL && g_cust.ent != 0 && g_cust.handle[0] != 0) {
            int health = ped_dead(&g_cust) ? 0 : ped_health(&g_cust);
            if (health == 0) why = "the customer is dead";
            else if (health > 0 && g_crew_cust_health > 0 && health < g_crew_cust_health) why = "you hurt the customer";
            else if (health > 0 && g_crew_cust_health == 0) g_crew_cust_health = health;
        }
        if (why == NULL && g_risk_mode == RISK_ROB && g_risk_state == R_FIGHT) why = "the customer fights you";
        if (why == NULL) return;
        x_begin(X_RISK);
        for (i = 0; i < MAX_FOES && x_on(X_RISK); i++)
            if (g_foe[i]->ent != 0 && g_foe_ready[i] && !ped_dead(g_foe[i])) foe_attack(g_foe[i], you);
        g_crew_state = 2;
        risk_key(VK_CREW_FIGHT, 0);
        logf_("crew: %s: the guards go for you (%d of them)", why, alive);
        return;
    }
    if (alive == 0 && coming == 0) {
        gang_leave();
        crew_over("the guards are dead");
    } else if (alive > 0 && near2 > 110.0f * 110.0f && near2 < 1e11f) {
        gang_leave();
        crew_over("you got away from the guards");
    }
}

/* The order's first sign of life at the drop-off ("CUST S"): what will it be? Once an order. */
static int risk_roll(float x, float y, float z) {
    int i;
    if (g_risk_rolled) return g_risk_mode;
    if (risk_robbed()) {                /* an earlier order's robbers, or their bodies, still had your drugs */
        risk_key(VK_RISK_GONE, 130);
        logf_("risk: a new order: what the last one's robbers took is gone");
    }
    gang_leave();                       /* a trap of an earlier order that is still about */
    if (g_risk_mode == RISK_ROB && (g_risk_state == R_HOLD || g_risk_state == R_FIGHT || g_risk_state == R_AFTER)) cust_walk();   /* and a robber */
    else if (g_risk_mode == RISK_ROB && g_risk_state == R_LOOT) slot_leave(&g_cust, false);
    g_risk_called = g_risk_bolt = false;
    g_early_tries = g_early_looks = 0;
    g_rob_down = false;
    g_risk_rolled = true;
    g_risk_mode = RISK_NONE;
    g_risk_state = R_WAIT;
    g_risk_misses = 0;
    g_risk_spot[0] = x; g_risk_spot[1] = y; g_risk_spot[2] = z;
    for (i = 0; i < MAX_FOES; i++) g_foe_asked[i] = g_foe_ready[i] = g_body_on[i] = false;
    if (!risk_key_stays()) risk_key(0, 0);
    if (!x_on(X_RISK) || g_rset.rob + g_rset.gang <= 0 || g_cust.blocked) return RISK_NONE;
    g_risk_mode = risk_pick((int)(risk_rand() % 100), g_rset.rob, g_rset.gang);
    g_gang_n = g_rset.size;
    if (g_risk_mode != RISK_NONE) logf_("risk: this order is %s", g_risk_mode == RISK_ROB ? "a stick-up" : "a rival gang's trap");
    return g_risk_mode;
}

/* The order is over as far as the scripts go ("CUST W"). True: the customer does not walk off,
 * he is a robber in the middle of it (calling the order off does not get you out of a hold-up). */
static bool risk_job_over(void) {
    g_risk_rolled = false;
    crew_job_over();
    /* Robbed: it goes on until you have looted them or they are gone (risk_step sees it through). */
    if (risk_robbed()) return g_risk_mode == RISK_ROB;
    if (g_risk_mode == RISK_ROB && (g_risk_state == R_HOLD || g_risk_state == R_FIGHT) && g_cust.ent != 0) {
        g_risk_bolt = true;
        return true;
    }
    if (g_risk_mode == RISK_GANG && g_risk_state == R_HOLD) { g_risk_bolt = true; return false; }
    if (g_risk_mode == RISK_GANG && g_risk_state == R_FIGHT) return false;     /* they are still after you: risk_step sees it through */
    if (g_risk_mode == RISK_GANG) gang_leave();
    g_risk_mode = RISK_NONE;
    if (!risk_key_stays()) risk_key(0, 0);
    return false;
}

/* "CUST V": the script sends the customer to your car. A robber comes with his gun out instead. */
static bool risk_called(void) {
    if (g_risk_mode != RISK_ROB) return false;
    g_risk_called = true;
    return true;
}

/* From the hold-up or the attack until the order is off: no sale. */
static bool risk_busy(void) {
    return g_state == 1 && ((g_risk_mode != RISK_NONE && g_risk_state != R_WAIT) || g_risk_mode == RISK_GANG || g_crew_state == 2);
}

/* A trap: the gangsters instead of the customer, side by side at the drop-off. Asked for once each. */
static void gang_spawn(float x, float y, float z, float heading) {
    float rad = heading * 0.01745329252f, rx = cosf(rad), ry = sinf(rad);
    uint32_t first = risk_rand();
    int i;
    for (i = 0; i < g_gang_n && i < MAX_FOES; i++) {
        float side = i == 0 ? 1.7f : i == 1 ? -1.7f : 3.4f;     /* 0.17.3: the customer stands in the middle */
        if (g_foe_asked[i]) continue;
        g_foe_asked[i] = true;
        g_foe[i]->who = g_gang_who[i];
        slot_spawn(g_foe[i], x + rx * side, y + ry * side, z, heading, g_gang_models[(first + (uint32_t)i) % 4]);
    }
}

/* They are dead and their bodies hold what they took. 0.32.0: loot one the game's way (the
 * game's looting, its animation included): it is yours again. Only a body the game has already
 * taken away counts when you walk up to where it lay. */
static void loot_step(const float *at) {
    bool any = false, at_one = false;
    int i;
    if (g_risk_key == 0) risk_key(VK_RISK_DOWN, 0);
    for (i = 0; i < MAX_FOES; i++) {
        float dx, dy, d2;
        const Slot *b = g_risk_mode == RISK_ROB ? (i == 0 ? &g_cust : NULL) : g_foe[i];
        bool there;
        if (!g_body_on[i]) continue;
        dx = at[0] - g_body[i][0];
        dy = at[1] - g_body[i][1];
        d2 = dx * dx + dy * dy;
        there = b != NULL && b->ent != 0 && b->handle[0] != 0 && ped_live(b->ent, b->ent_id);
        if (there ? ped_looted(b) : d2 <= LOOT_NEAR * LOOT_NEAR && fabsf(at[2] - g_body[i][2]) < 3.0f) at_one = true;
        if (d2 <= LOOT_FAR * LOOT_FAR) any = true;
    }
    if (at_one) {
        if (g_risk_mode == RISK_ROB) slot_leave(&g_cust, false); else gang_leave();
        g_risk_state = R_DONE;
        risk_key(VK_RISK_LOOT, 130);
        logf_("risk: you looted your drugs back off the body");
        if (!g_risk_rolled) g_risk_mode = RISK_NONE;
        return;
    }
    if (!any || ++g_loot_looks > LOOT_LOOKS) {
        if (g_risk_mode == RISK_ROB) slot_leave(&g_cust, false); else gang_leave();
        risk_gone(any ? "the bodies lay there too long: the drugs are gone" : "you left the bodies behind: the drugs are gone");
    }
}
/* A dead one's body may have moved since he was last seen alive. */
static void body_look(int i, const Slot *s) {
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
    if (s->ent != 0 && s->handle[0] != 0 && ped_live(s->ent, s->ent_id) && car_coords(s->handle, his)
        && (his[0] != 0.0f || his[1] != 0.0f)) body_at(i, his);
}
/* The hold-up starts: its clocks. `dist` is how far the nearest of them is. */
static void hold_begin(float dist) {
    float run = dist + 7.0f;
    g_risk_left = HOLD_STEPS;
    g_risk_grace = HOLD_GRACE;
    g_risk_looks = g_hold_looks = g_arm_tries = 0;
    g_risk_run2 = run * run;
    g_risk_state = R_HOLD;
}
/* In a hold-up, one who got no gun the first time is given one again, four times at most. */
static void hold_rearm(Slot *s, const uint64_t *you) {
    if (s->gun != 0 || g_hold_looks % 9 != 0 || g_arm_tries >= 4) return;
    g_arm_tries++;
    if (foe_arm(s) && x_on(X_RISK)) foe_aim(s, you);
}

static void rob_step(const uint64_t *you, const float *at) {
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
    Slot *s = &g_cust;
    float dx, dy, d2;
    int health;
    const char *why = NULL;
    if (g_risk_state == R_LOOT) {
        if (g_loot_looks % 9 == 0) body_look(0, s);
        loot_step(at);
        return;
    }
    if (s->ent == 0 || s->handle[0] == 0) {
        if (g_risk_state == R_AFTER) risk_gone("the robber is gone, and your drugs with him");
        else if (g_risk_state != R_WAIT) risk_over("the robber is gone");
        return;
    }
    if (ped_dead(s)) {
        if (g_risk_state == R_WAIT) { g_risk_mode = RISK_NONE; logf_("risk: the robber died before he drew"); return; }
        if (g_risk_state == R_AFTER) {
            /* His body stays where it is, in the customer's place, until you have been to it. */
            if (!g_body_on[0]) body_at(0, at);
            body_look(0, s);
            g_risk_state = R_LOOT;
            g_loot_looks = 0;
            risk_key(VK_RISK_DOWN, 0);
            logf_("risk: the robber is dead: his body holds your drugs");
            return;
        }
        slot_leave(s, false);
        risk_over("the robber is dead");
        return;
    }
    if (!car_coords(s->handle, his)) return;
    dx = at[0] - his[0];
    dy = at[1] - his[1];
    d2 = dx * dx + dy * dy;
    if (g_risk_state == R_WAIT) {
        bool armed;
        /* 0.17.1 ("the robber doesnt have a gun when im in the car"): called over to your car he
         * held you up at 30 m right after he was made, before the game had his gun ready ("no
         * weapon", then its files never came). So he is armed a few seconds after he appears,
         * the gun hidden, and it only comes out at the hold-up. Four tries, two seconds apart. */
        if (s->gun == 0 && s->age > 86 && g_early_tries < 4 && g_early_looks++ % 10 == 0) {
            g_early_tries++;
            x_begin(X_RISK);
            if (foe_arm(s)) {
                if (!ped_native(s, RVA_NAT_CONCEAL, 1, 0, NULL)) { x_fault(X_RISK, "hiding a ped's weapon"); return; }
                logf_("risk: the robber is armed ahead of time, the gun hidden (try %d)", g_early_tries);
            }
            if (!x_on(X_RISK)) return;
        }
        if (s->gun != 0 && !s->arm_has) {       /* 0.23.2: is it his yet? If not, the next way */
            foe_stock(s, you);
            if (!x_on(X_RISK)) return;
        }
        if (fabsf(at[2] - his[2]) > 4.0f || d2 > (g_risk_called ? 30.0f * 30.0f : 7.0f * 7.0f)) return;
        x_begin(X_RISK);
        if (!ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL)) { x_fault(X_RISK, "making a ped aim at you"); return; }
        if (s->gun != 0) {
            /* Armed ahead of time: the gun comes out. */
            armed = ped_native(s, RVA_NAT_CONCEAL, 0, 0, NULL) && ped_native(s, RVA_NAT_WEAPON_VISIBLE, 1, 0, NULL) && foe_draw(s, 0);
            s->gun_looks = 0;
            s->gun_seen = false;
        } else armed = foe_arm(s);
        if (!x_on(X_RISK)) return;
        foe_aim(s, you);
        g_risk_health = ped_health(s);
        hold_begin(sqrtf(d2));
        risk_key(VK_RISK_HOLD, 0);
        logf_("risk: the customer holds you up (%s)", armed ? "armed" : "unarmed");
        return;
    }
    if (d2 > 120.0f * 120.0f) {
        cust_walk();
        if (g_risk_state == R_AFTER) risk_gone("the robber got away with your drugs");
        else risk_over("you got away from the robber");
        return;
    }
    if (g_risk_state == R_FIGHT || g_risk_state == R_AFTER) {
        if (g_risk_state == R_AFTER) {
            bool down;
            body_at(0, his);
            /* 0.17.2: beaten down (not dead) he can be looted too; 0.32.0: the game's own looting. */
            down = ped_down(s);
            if (ped_looted(s)) {
                slot_leave(s, false);
                g_risk_state = R_DONE;
                risk_key(VK_RISK_LOOT, 130);
                logf_("risk: you looted your drugs back off the robber (%s)", down ? "knocked out" : "alive");
                if (!g_risk_rolled) g_risk_mode = RISK_NONE;
                return;
            }
            if (down != g_rob_down) {
                g_rob_down = down;
                if (down) { risk_key(VK_RISK_DOWN, 0); logf_("risk: the robber is down: loot him for your drugs"); }
                else if (g_risk_key == VK_RISK_DOWN) { risk_key(0, 0); logf_("risk: the robber is up again"); }
            }
        }
        if (s->gun != 0 && !s->gun_seen && s->gun_looks < 60 && g_x_guard < 60) x_begin(X_RISK);   /* 0.17.2: the draws are guarded */
        foe_gun_keep(s, you, false);
        return;
    }
    if (g_risk_state == R_HOLD) {
        if (g_x_guard < 60) x_begin(X_RISK);        /* the looks below are new too */
        g_hold_looks++;
        hold_rearm(s, you);
        if (!x_on(X_RISK)) return;
        foe_gun_keep(s, you, true);
        if (!x_on(X_RISK)) return;
        health = ped_health(s);
        if (g_risk_grace > 0) g_risk_grace--;
        if (g_risk_bolt) why = "you called the order off";
        else if (d2 > g_risk_run2) why = "you ran";
        else if (health >= 0 && g_risk_health > 0 && health < g_risk_health) why = "you hurt him";
        else if (you_shoot(you)) why = "you fired";
        else if (g_risk_grace == 0 && you_aim_at(s)) why = "you aimed at him";
        if (!x_on(X_RISK)) return;
        if (why != NULL) {
            foe_attack(s, you);
            g_risk_state = R_FIGHT;
            risk_key(VK_RISK_FIGHT, 0);
            logf_("risk: %s: he fights", why);
            return;
        }
        /* The six seconds run while he is close; after fifteen he has had enough of waiting. */
        if (d2 <= 8.0f * 8.0f || ++g_risk_looks > 130) g_risk_left--;
        if (g_risk_left <= 0) {
            /* 0.16.0: he takes it and then shoots; what he took is on him until he is dead and looted. */
            rob_take(you);
            if (g_state != 1) return;
            body_at(0, his);
            if (s->gun == 0) foe_arm(s);
            if (x_on(X_RISK)) foe_attack(s, you);
            g_risk_state = R_AFTER;
            risk_key(VK_RISK_ROBBED, 130);
            logf_("risk: you were robbed; he opens fire (%s)", s->gun != 0 ? "armed" : "unarmed");
        }
    }
}

/* Every living gangster who is ready goes for you. */
static void gang_attack(const uint64_t *you) {
    int i;
    for (i = 0; i < MAX_FOES && x_on(X_RISK); i++)
        if (g_foe[i]->ent != 0 && g_foe_ready[i] && !ped_dead(g_foe[i])) foe_attack(g_foe[i], you);
}

/* 0.16.0: a trap is a hold-up by several. They wait at the drop-off, guns given; when you are
 * within 25 m they come at you aiming, and from there it is the robber's hold-up: fight back and
 * they shoot, stand still and they take what you have and then shoot. */
static void gang_step(const uint64_t *you, const float *at) {
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
    float near2 = 1e12f;
    int i, made = 0, alive = 0, coming = 0, ready = 0;
    bool hurt = false, aimed = false, looted = false;
    const char *why = NULL;
    if (g_risk_state == R_LOOT) {
        if (g_loot_looks % 9 == 0) for (i = 0; i < MAX_FOES; i++) body_look(i, g_foe[i]);
        loot_step(at);
        return;
    }
    if (g_risk_state == R_HOLD) g_hold_looks++;
    for (i = 0; i < MAX_FOES; i++) {
        Slot *s = g_foe[i];
        int health;
        if (s->wait > 0) coming++;
        if (s->ent == 0) continue;
        made++;
        if (ped_dead(s)) continue;
        alive++;
        if (!g_foe_ready[i]) {
            if (s->handle[0] == 0) continue;
            g_foe_ready[i] = true;
            x_begin(X_RISK);
            foe_arm(s);
            g_foe_health[i] = ped_health(s);
            if (!x_on(X_RISK)) return;
            if (g_risk_state == R_FIGHT || g_risk_state == R_AFTER) foe_attack(s, you);
            else if (g_risk_state == R_HOLD) foe_aim(s, you);
            continue;
        }
        ready++;
        if (g_risk_state == R_HOLD) {
            if (g_x_guard < 60) x_begin(X_RISK);
            hold_rearm(s, you);
            if (!x_on(X_RISK)) return;
        }
        if (s->gun != 0) {
            if (s->gun_looks < 60 && g_x_guard < 60) x_begin(X_RISK);
            foe_gun_keep(s, you, g_risk_state == R_HOLD);
            if (!x_on(X_RISK)) return;
        }
        health = ped_health(s);
        if (health >= 0 && g_foe_health[i] > 0 && health < g_foe_health[i]) hurt = true;
        if (g_risk_state == R_HOLD && g_risk_grace == 0 && !aimed && you_aim_at(s)) aimed = true;
        if (car_coords(s->handle, his)) {
            float ex = at[0] - his[0], ey = at[1] - his[1];
            if (ex * ex + ey * ey < near2) near2 = ex * ex + ey * ey;
            body_at(i, his);
            /* 0.17.2: one of them beaten down (not dead); 0.32.0: looted the game's way */
            if (g_risk_state == R_AFTER && ped_looted(s)) looted = true;
        }
    }
    if (looted) {
        gang_leave();
        g_risk_state = R_DONE;
        risk_key(VK_RISK_LOOT, 130);
        logf_("risk: you looted your drugs back off one of the gang (knocked out)");
        if (!g_risk_rolled) g_risk_mode = RISK_NONE;
        return;
    }
    if (!x_on(X_RISK)) return;
    if (g_risk_state == R_WAIT) {
        if (made == 0) {
            /* None was made (the game knows none of the models, or would not): an ordinary order after all. */
            if (coming == 0 && ++g_risk_misses > 60) {
                g_risk_mode = RISK_NONE;
                logf_("risk: no gangster could be made; the customer comes instead");
            }
            return;
        }
        if (alive == 0 && coming == 0) { gang_leave(); risk_over("the gang is dead"); return; }
        if (hurt) {
            x_begin(X_RISK);
            gang_attack(you);
            g_risk_state = R_FIGHT;
            risk_key(VK_GANG_FIGHT, 0);
            logf_("risk: you hurt one of the gang: they fight (%d of them)", alive);
            return;
        }
        if (ready == 0 || near2 > 25.0f * 25.0f) return;
        x_begin(X_RISK);
        for (i = 0; i < MAX_FOES && x_on(X_RISK); i++) {
            Slot *s = g_foe[i];
            if (s->ent == 0 || !g_foe_ready[i] || ped_dead(s)) continue;
            if (!ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL)) { x_fault(X_RISK, "making a ped aim at you"); return; }
            foe_aim(s, you);
        }
        if (!x_on(X_RISK)) return;
        hold_begin(sqrtf(near2));
        risk_key(VK_RISK_GANG, 0);
        if (g_cust.ent != 0) { cust_walk(); logf_("risk: the customer was the bait: he walks off"); }
        logf_("risk: the gang holds you up (%d of them)", alive);
        return;
    }
    if (g_risk_state == R_HOLD) {
        if (alive == 0 && coming == 0) { gang_leave(); risk_over("the gang is dead"); return; }
        if (g_risk_grace > 0) g_risk_grace--;
        if (g_risk_bolt) why = "you called the order off";
        else if (near2 < 1e11f && near2 > g_risk_run2) why = "you ran";
        else if (hurt) why = "you hurt one of them";
        else if (you_shoot(you)) why = "you fired";
        else if (aimed) why = "you aimed at them";
        if (!x_on(X_RISK)) return;
        if (why != NULL) {
            gang_attack(you);
            g_risk_state = R_FIGHT;
            risk_key(VK_GANG_FIGHT, 0);
            logf_("risk: %s: the gang fights", why);
            return;
        }
        if (near2 <= 8.0f * 8.0f || ++g_risk_looks > 130) g_risk_left--;
        if (g_risk_left <= 0) {
            rob_take(you);
            if (g_state != 1) return;
            gang_attack(you);
            g_risk_state = R_AFTER;
            risk_key(VK_RISK_ROBBED, 130);
            logf_("risk: the gang robbed you; they open fire (%d of them)", alive);
        }
        return;
    }
    if (g_risk_state == R_AFTER) {
        if (alive == 0 && coming == 0) {
            g_risk_state = R_LOOT;
            g_loot_looks = 0;
            risk_key(VK_RISK_DOWN, 0);
            logf_("risk: the gang is dead: their bodies hold your drugs");
        } else if (alive > 0 && near2 > 110.0f * 110.0f && near2 < 1e11f) {
            gang_leave();
            risk_gone("the gang got away with your drugs");
        }
        return;
    }
    if (g_risk_state != R_FIGHT) return;
    if (alive == 0 && coming == 0) {
        gang_leave();
        risk_over("the gang is dead");
    } else if (alive > 0 && near2 > 110.0f * 110.0f && near2 < 1e11f) {
        gang_leave();
        risk_over("you got away from the gang");
    }
}

/* Once a tick. */
static void risk_step(void) {
    __declspec(align(16)) uint64_t you[2] = { 0, 0 };
    __declspec(align(16)) float at[4] = { 0, 0, 0, 0 };
    int i;
    bool trouble;
    if (g_state != 1) return;
    for (i = 0; i < MAX_FOES; i++) slot_step(g_foe[i]);
    if (g_risk_key_ticks > 0 && --g_risk_key_ticks == 0) g_risk_key = 0;
    /* A big customer's car, once his order is over: looked at every two seconds, for ten minutes. */
    if (g_crew_car_done > 0 && ++g_crew_car_done % 86 == 0 && x_on(X_CAR) && crew_car_drop(g_crew_car_done > 25800)) g_crew_car_done = 0;
    trouble = g_risk_mode != RISK_NONE && g_risk_state != R_DONE;
    if ((!trouble && g_crew_state == 0) || g_tick % 5 != 0) return;
    if (!x_on(X_RISK)) return;
    if (!g_risk_guarded) { g_risk_guarded = true; x_begin(X_RISK); }
    if (!you_handle(you) || !car_coords(you, at)) return;
    if (g_crew_state != 0) crew_step(you, at);
    if (!trouble || !x_on(X_RISK)) return;
    if (g_risk_mode == RISK_ROB) rob_step(you, at);
    else gang_step(you, at);
}

/* ------------------------------------------------------------------------------------------
 * 0.19.0 ("now build step 3"): bodyguards, and crews that fight for you.
 *     drug_dealer: CUST J <n, 1 to 3>   the crew member you last locked on to and pressed
 *                                       Triangle at becomes bodyguard n (no new ped)
 *     drug_dealer: CUST G <n> <x> <y> <z> <heading> <model, 16 hex>
 *                                       bodyguard n exists: kept if he lives, made at that spot
 *                                       if the game took him away (or he is 150 m behind)
 *     drug_dealer: CUST U <n>           he is let go and walks off (0: all); also what the
 *                                       scripts answer when key code 0x9C + n - 1 said he died
 * A bodyguard is put in your own group (PED::GET_PED_GROUP_INDEX of you; you lead one in this
 * game) and in your relationship group: following you, getting into your car and standing up
 * for you are then the game's own doing. What this plugin adds: if the game says he is not in
 * the group he is told to follow you; if he is not in your vehicle after five seconds he is
 * told to get in (seat n, the back seats first); and whoever of this mod's attackers fights
 * you (a robber, a rival gang, a customer's guards) he is sent at, armed as they are armed.
 * The crew of a corner you stand near does that last part too, and goes back to standing.
 * Key codes: 0x9A asked while a crew member may be hired, "down" once when you locked on to
 * one and pressed; 0x9B "down" while this works; 0xE9 to 0xED "down" while bodyguard 1 to 5 is
 * dead and the scripts have not said "CUST U" (0.25.0, "you can hire five bodyguards": they were
 * three, on 0x9C to 0x9E; five there would have reached Shift, 0xA0). Bodyguards 4 and 5 do not
 * get into your car (it has no seat for them): as members of your group the game brings them
 * after you when you stop. */
#define MAX_BODY 5
#define VK_HIRE        0x9A
#define VK_HIRE_ALIVE  0x9B
#define VK_SWAP_ALIVE  0x9F    /* 0.21.0: "down" while "CUST R" (swap a crew member out) works */
#define VK_BODY_DEAD   0xE9
#define RVA_NAT_GROUP_OF        0x04bcc890ull   /* PED::GET_PED_GROUP_INDEX(ped) -> the group's handle (16 bytes) */
#define RVA_NAT_GROUP_MEMBER    0x04bd7b80ull   /* PED::SET_PED_AS_GROUP_MEMBER(ped, group) */
#define RVA_NAT_IS_GROUP_MEMBER 0x04bd0840ull   /* PED::IS_PED_GROUP_MEMBER(ped, group, 0) -> bool */
#define RVA_NAT_GROUP_LEAVE     0x04bd43f0ull   /* PED::REMOVE_PED_FROM_GROUP(ped) */
#define RVA_NAT_GROUP_TELEPORT  0x04bd8430ull   /* PED::SET_PED_CAN_TELEPORT_TO_GROUP_LEADER(ped, group, on) */
#define RVA_NAT_REL_GROUP       0x04bda5d0ull   /* PED::SET_PED_RELATIONSHIP_GROUP_HASH(ped, hash) */
#define RVA_NAT_REL_GROUP_OF    0x04bcd6a0ull   /* PED::GET_PED_RELATIONSHIP_GROUP_HASH(ped) -> hash (yours: 6f0783f5, "PLAYER") */
#define RVA_NAT_VEHICLE_USING   0x04bf5050ull   /* PED::GET_VEHICLE_PED_IS_USING(ped, 0) -> vehicle */
#define RVA_NAT_IN_ANY_VEHICLE  0x04bf5e90ull   /* PED::IS_PED_IN_ANY_VEHICLE(ped, 0, 0, 0) -> bool */
__declspec(align(16)) static Slot g_bg0 = { .who = "bodyguard 1", .customer = true };
__declspec(align(16)) static Slot g_bg1 = { .who = "bodyguard 2", .customer = true };
__declspec(align(16)) static Slot g_bg2 = { .who = "bodyguard 3", .customer = true };
__declspec(align(16)) static Slot g_bg3 = { .who = "bodyguard 4", .customer = true };
__declspec(align(16)) static Slot g_bg4 = { .who = "bodyguard 5", .customer = true };
static Slot *const g_bg[MAX_BODY] = { &g_bg0, &g_bg1, &g_bg2, &g_bg3, &g_bg4 };
static bool      g_body_dead[MAX_BODY];
static bool      g_body_guarded;
static ULONGLONG g_hire_until, g_hire_fired;
/* 0.56.0 (set 193: "ask around the gang members to find their leader ... go up and ask to supply
 * them"): while drug_turf.luau asks (key code 0xE7, every tick), locking on to one of a gang's
 * men standing at peace shows "Find the boss"; on its leader ("CUST l <place>", 0: none here)
 * "Talk business". Triangle: key code 0xE7 answers down once for a man not asked before, 0xE2
 * for one asked already, 0xE1 for the leader. */
static ULONGLONG g_gang_until, g_gang_fired[3];
static int       g_gang_slot = -1, g_gang_boss;
static uint64_t  g_gang_asked;          /* a bit a place: asked on this visit */
static bool      g_gang_off;
static int       g_hire_slot = -1;      /* the crew member you are locked on to, or were last */
static bool      g_hire_off;
static const int g_ally_attrs[5][2] = { { 7, 1 }, { 8, 0 }, { 23, 1 }, { 17, 1 }, { 85, 0 } };  /* as foe_attack */

static bool slot_alive(const Slot *s) {
    return s->ent != 0 && s->handle[0] != 0 && s->wait == 0 && ped_live(s->ent, s->ent_id);
}

/* Those of this mod's attackers who are fighting you right now. */
static int body_threats(Slot **out) {
    int n = 0, i;
    bool fight = g_risk_mode != RISK_NONE && (g_risk_state == R_FIGHT || g_risk_state == R_AFTER);
    if (fight && g_risk_mode == RISK_ROB && slot_alive(&g_cust) && !ped_dead(&g_cust)) out[n++] = &g_cust;
    if ((fight && g_risk_mode == RISK_GANG) || g_crew_state == 2)
        for (i = 0; i < MAX_FOES; i++) if (slot_alive(g_foe[i]) && !ped_dead(g_foe[i])) out[n++] = g_foe[i];
    if (g_rival_hot)                             /* 0.22.0: a rival corner's crew fighting you */
        for (i = 0; i < MAX_RIVAL; i++) if (slot_alive(g_rival[i]) && !ped_dead(g_rival[i])) out[n++] = g_rival[i];
    if (g_dl_state == 1 && slot_alive(&g_dealer) && !ped_dead(&g_dealer)) out[n++] = &g_dealer;   /* 0.23.0 */
    if (g_dl_hot)                                /* 0.29.0 */
        for (i = 0; i < MAX_DLG; i++) if (slot_alive(g_dlg[i]) && !ped_dead(g_dlg[i])) out[n++] = g_dlg[i];
    return n;
}

static void body_follow(Slot *s, int k, const uint64_t *you) {
    __declspec(align(16)) uint64_t args[16] = { 0 };
    static const float side[MAX_BODY] = { -1.2f, 1.2f, 0.0f, -2.2f, 2.2f }, back[MAX_BODY] = { -1.8f, -1.8f, -3.0f, -3.6f, -3.6f };
    float off[4] = { side[k % MAX_BODY], back[k % MAX_BODY], 0.0f, 0.0f };
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = you[0];
    args[3] = you[1];
    memcpy(&args[4], off, sizeof off);  /* behind you, to one side */
    args[6] = float_bits(2.0f);         /* pace: a jog */
    args[7] = (uint64_t)(uint32_t)-1;   /* for as long as it takes */
    args[8] = float_bits(2.5f);         /* how near he comes */
    args[9] = 1;                        /* and stays with you */
    s->body_follow = 0;
    if (!native_run(RVA_NAT_FOLLOW_OFFSET, args, NULL) || !ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL))
        x_fault(X_BODY, "telling a bodyguard to follow you");
}

static bool body_in_group(const Slot *s, const uint64_t *group) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = group[0];
    args[3] = group[1];
    return native_run(RVA_NAT_IS_GROUP_MEMBER, args, ret) && (ret[0] & 0xff) != 0;
}

static bool your_group(const uint64_t *you, uint64_t *group) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    group[0] = group[1] = 0;
    if (!handle_native(you, RVA_NAT_GROUP_OF, 0, 0, ret)) return false;
    group[0] = ret[0];
    group[1] = ret[1];
    return (group[0] | group[1]) != 0;
}

/* He may move, joins your group and your side. */
static void body_setup(Slot *s, const uint64_t *you) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t group[2] = { 0, 0 };
    uint32_t rel = 0;
    bool ok;
    int i;
    if (!g_body_guarded) { g_body_guarded = true; x_begin(X_BODY); }
    s->body_set = true;
    s->body_member = s->body_fight = s->body_car = false;
    s->body_looks = s->body_far = s->body_follow = 0;
    ok = ped_native(s, RVA_NAT_BLOCK_EVENTS, 0, 0, NULL) && ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL)
      && ped_native(s, RVA_NAT_KEEP_TASK, 0, 0, NULL);
    for (i = 0; i < 5 && ok; i++) ok = ped_native(s, RVA_NAT_COMBAT_ATTR, (uint64_t)g_ally_attrs[i][0], (uint64_t)g_ally_attrs[i][1], NULL);
    ok = ok && ped_native(s, RVA_NAT_ACCURACY, 45, 0, NULL);
    if (!ok) { x_fault(X_BODY, "setting a bodyguard up"); return; }
    if (handle_native(you, RVA_NAT_REL_GROUP_OF, 0, 0, ret)) rel = (uint32_t)ret[0];
    if (rel != 0 && !ped_native(s, RVA_NAT_REL_GROUP, rel, 0, NULL)) { x_fault(X_BODY, "putting a bodyguard on your side"); return; }
    if (your_group(you, group)) {
        args[0] = s->handle[0];
        args[1] = s->handle[1];
        args[2] = group[0];
        args[3] = group[1];
        if (!native_run(RVA_NAT_GROUP_MEMBER, args, NULL)) { x_fault(X_BODY, "putting a bodyguard in your group"); return; }
        args[4] = 1;
        if (!native_run(RVA_NAT_GROUP_TELEPORT, args, NULL)) { x_fault(X_BODY, "letting a bodyguard catch up"); return; }
        s->body_member = body_in_group(s, group);
    }
    logf_("%s: with you now (your group %016llx%016llx, in it: %s; your side %08x)", s->who,
          (unsigned long long)group[0], (unsigned long long)group[1], s->body_member ? "yes" : "not yet", rel);
}

static void body_ride(Slot *s, int k, const uint64_t *car) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    int seat = k == 2 ? 0 : k + 1;      /* the back seats first: the one beside you is the customer's */
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = car[0];
    args[3] = car[1];
    args[4] = 20000;
    args[5] = (uint64_t)(uint32_t)seat;
    args[6] = float_bits(2.0f);
    args[7] = 1;
    s->body_car = true;
    if (!native_run(RVA_NAT_ENTER_VEHICLE, args, NULL) || !ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL))
        x_fault(X_BODY, "telling a bodyguard to get into your car");
    else logf_("%s: told to get into your car, seat %d", s->who, seat);
}

/* Once a second, for one bodyguard. */
static void body_keep(Slot *s, int k, const uint64_t *you, const float *at, bool fight) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t car[2] = { 0, 0 };
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
    bool in;
    if (s->ent == 0) return;
    if (!ped_live(s->ent, s->ent_id)) {             /* the game took him away: he is made again when asked */
        s->ent = 0;
        s->handle[0] = s->handle[1] = 0;
        s->body_set = false;
        logf_("%s: the game removed him", s->who);
        return;
    }
    if (s->handle[0] == 0 || s->wait > 0) return;
    if (ped_dead(s)) {
        g_body_dead[k] = true;
        ped_native(s, RVA_NAT_GROUP_LEAVE, 0, 0, NULL);
        logf_("%s: he is dead", s->who);
        slot_leave(s, false);
        s->body_set = false;
        return;
    }
    if (!s->body_set) { body_setup(s, you); return; }
    s->body_looks++;
    s->body_follow++;
    if (s->body_looks == 2 && !s->body_member) {
        __declspec(align(16)) uint64_t group[2] = { 0, 0 };
        s->body_member = your_group(you, group) && body_in_group(s, group);
        logf_("%s: two seconds on he is %s", s->who, s->body_member ? "in your group" : "not in your group: told to follow you instead");
        if (!s->body_member) body_follow(s, k, you);
    }
    if (fight || s->body_looks < 2) return;
    if (handle_native(you, RVA_NAT_VEHICLE_USING, 0, 0, ret)) { car[0] = ret[0]; car[1] = ret[1]; }
    memset(ret, 0, sizeof ret);
    in = ped_native(s, RVA_NAT_IN_ANY_VEHICLE, 0, 0, ret) && (ret[0] & 0xff) != 0;
    if (car[0] != 0) {
        if (in) s->body_far = 0;
        else if (k < 3 && (++s->body_far == 5 || (s->body_far % 15 == 0 && s->body_far <= 45))) body_ride(s, k, car);
        return;
    }
    s->body_far = 0;
    if (s->body_car) {                              /* you got out: so does he */
        s->body_car = false;
        if (in) ped_native(s, RVA_NAT_LEAVE_ANY_VEHICLE, 0, 0, NULL);
        else ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
        ped_native(s, RVA_NAT_KEEP_TASK, 0, 0, NULL);
        s->body_follow = 0;
        return;
    }
    if (!s->body_member && !in && s->body_follow >= 5 && car_coords(s->handle, his)) {
        float dx = his[0] - at[0], dy = his[1] - at[1];
        if (dx * dx + dy * dy > 64.0f) body_follow(s, k, you);
    }
}

/* A bodyguard or a crew member and the fight: sent at one of them, his gun looked after. */
static void ally_fight(Slot *s, int idx, const uint64_t *you, Slot **foes, int n) {
    Slot *f = foes[idx % n];
    if (!s->body_fight || s->body_foe[0] != f->handle[0] || s->body_foe[1] != f->handle[1]) {
        __declspec(align(16)) uint64_t args[8] = { 0 };
        bool ok;
        int i;
        if (!g_body_guarded) { g_body_guarded = true; x_begin(X_BODY); }
        if (f->blocked) return;                             /* 0.21.3: never you */
        if (!s->sided) {
            /* 0.21.3: for a fight a crew member's events are let through again; on your side,
             * as a bodyguard is, a stray hit of yours does not make an enemy of him. */
            __declspec(align(16)) uint64_t side[4] = { 0 };
            s->sided = true;
            if (handle_native(you, RVA_NAT_REL_GROUP_OF, 0, 0, side) && (uint32_t)side[0] != 0)
                ped_native(s, RVA_NAT_REL_GROUP, (uint32_t)side[0], 0, NULL);
        }
        if (s->gun == 0) foe_arm(s);
        ok = ped_native(s, RVA_NAT_BLOCK_EVENTS, 0, 0, NULL) && ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
        for (i = 0; i < 5 && ok; i++) ok = ped_native(s, RVA_NAT_COMBAT_ATTR, (uint64_t)g_ally_attrs[i][0], (uint64_t)g_ally_attrs[i][1], NULL);
        ok = ok && ped_native(s, RVA_NAT_ACCURACY, (s->kit & 1) ? 75 : 45, 0, NULL);      /* 0.27.0: trained */
        args[0] = s->handle[0];
        args[1] = s->handle[1];
        args[2] = f->handle[0];
        args[3] = f->handle[1];
        args[5] = 16;
        ok = ok && native_run(RVA_NAT_COMBAT_PED, args, NULL) && ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
        s->body_fight = true;
        s->body_foe[0] = f->handle[0];
        s->body_foe[1] = f->handle[1];
        s->gun_seen = false;
        s->gun_looks = 0;
        if (!ok) { x_fault(X_BODY, "sending a ped at an attacker"); return; }
        logf_("%s: goes for %s", s->who, f->who);
    }
    foe_gun_keep(s, you, false);
}

/* The fight is over: a crew member stands on his corner again, a bodyguard is yours again. */
static void ally_rest(Slot *s, bool crew, int k, const uint64_t *you) {
    if (!s->body_fight) return;
    s->body_fight = false;
    s->body_foe[0] = s->body_foe[1] = 0;
    ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
    if (crew) {
        ped_native(s, RVA_NAT_BLOCK_EVENTS, 1, 0, NULL);
        ped_native(s, RVA_NAT_STAND_STILL, (uint64_t)(uint32_t)-1, 0, NULL);
        ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
        s->roaming = false;                     /* 0.25.0: a walker sets off again */
    } else {
        ped_native(s, RVA_NAT_KEEP_TASK, 0, 0, NULL);
        if (!s->body_member) body_follow(s, k, you);
    }
    logf_("%s: the fight is over", s->who);
}

/* ---- 0.20.0: the corner crew looks alive ("scattered about doing idle animations") --------
 * "CUST K ... <act>": he stands in looped clip 1 to 3, and now and then does a gesture on top
 * (then the loop again). TASK::PLAY_ENTITY_SCRIPTED_ANIM with the settings block the scripts
 * use for the kitchen (seen working on the player from a script; never on these peds before
 * 0.20.0, so it has a switch of its own, X_ANIM). Dictionary and clip hashes: Menyoo's
 * names.json, list "animations". Once a second, from body_step; never during a fight. */
#define RVA_NAT_ANIM_REQUEST   0x04469de0ull   /* STREAMING::REQUEST_ANIM_DICT(dictionary) */
#define RVA_NAT_ANIM_LOADED    0x04469400ull   /* STREAMING::HAS_ANIM_DICT_LOADED(dictionary) -> bool */
#define RVA_NAT_ANIM_PLAY      0x044c15b0ull   /* TASK::PLAY_ENTITY_SCRIPTED_ANIM(entity, settings block) */
#define RVA_NAT_ANIM_PLAYING   0x03c0e3e0ull   /* ENTITY::IS_ENTITY_PLAYING_ANIM(entity, dictionary, clip, 1) -> bool */
static const uint32_t g_idle[3][2] = {
    { 0xf00556ffu, 0xe58ba1fcu },       /* 1: arms crossed, "gang vibe" */
    { 0xad034d09u, 0xe58ba1fcu },       /* 2: texting on his phone */
    { 0xfcaac564u, 0xe58ba1fcu },       /* 3: arms crossed */
};
static const uint32_t g_gest[4][2] = {
    { 0xc0f66fa8u, 0x384a9cd5u },       /* a chuckle */
    { 0x35a34f6bu, 0x041688ffu },       /* a glance and a nod */
    { 0xbade5591u, 0x1bbe8072u },       /* waving something off */
    { 0xe29025e8u, 0xad4ec382u },       /* calling out with a wave */
};
static bool g_anim_guarded, g_anim_said, g_pair_said;
static int  g_anim_asks;

static bool anim_loaded(uint32_t dict) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    args[0] = dict;
    if (!native_run(RVA_NAT_ANIM_LOADED, args, ret)) { x_fault(X_ANIM, "asking for an idle clip"); return false; }
    if (ret[0] & 0xff) return true;
    if (g_anim_asks < 400) {            /* asked for now and then, not for ever */
        g_anim_asks++;
        memset(args, 0, sizeof args);
        args[0] = dict;
        if (!native_run(RVA_NAT_ANIM_REQUEST, args, NULL)) x_fault(X_ANIM, "asking for an idle clip");
    }
    return false;
}

static bool anim_play(const Slot *s, const uint32_t *clip, bool loop) {
    __declspec(align(16)) uint8_t block[0x90];
    __declspec(align(16)) uint64_t args[8] = { 0 };
    float one = 1.0f, blend = 0.4f;
    int forever = -1;
    uint32_t flags = loop ? 1u : 0u;
    memset(block, 0, sizeof block);
    memcpy(block + 0x08, &clip[0], 4);  memcpy(block + 0x0c, &clip[1], 4);
    memcpy(block + 0x14, &one, 4);      memcpy(block + 0x18, &one, 4);      /* rate, weight */
    memcpy(block + 0x20, &blend, 4);    memcpy(block + 0x24, &blend, 4);    /* blend in, out (seconds) */
    memcpy(block + 0x28, &forever, 4);  memcpy(block + 0x38, &flags, 4);
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = (uint64_t)block;
    return native_run(RVA_NAT_ANIM_PLAY, args, NULL);
}

/* ---- 0.51.0: the package hand-over ("physical packages ... like handing over packages") ----
 * "CUST G <dictionary> <clip>": the drop-off customer plays the game's hand-over clip once
 * (gameplay@interaction_ped@handover@sml_item_generic@hand@give / receive ..., clip front_0),
 * as soon as its dictionary is in (three seconds at most). Switch X_ANIM, as the crew's clips. */
static uint32_t g_cust_clip[2];
static int      g_cust_clip_wait;
static void cust_clip_step(void) {
    if (g_cust_clip_wait <= 0) return;
    if (!x_on(X_ANIM) || g_cust.ent == 0 || g_cust.handle[0] == 0 || !ped_live(g_cust.ent, g_cust.ent_id)) {
        logf_("customer: no clip %08x (%s)", g_cust_clip[1], x_on(X_ANIM) ? "no customer" : "animations are off");
        g_cust_clip_wait = 0;
        return;
    }
    if (!anim_loaded(g_cust_clip[0])) {
        if (--g_cust_clip_wait <= 0) logf_("customer: clip dictionary %08x did not load", g_cust_clip[0]);
        return;
    }
    g_cust_clip_wait = 0;
    if (!g_anim_guarded) { g_anim_guarded = true; x_begin(X_ANIM); }
    if (!anim_play(&g_cust, g_cust_clip, false)) { x_fault(X_ANIM, "playing the customer's hand-over clip"); return; }
    logf_("customer: hand-over clip %08x %08x played", g_cust_clip[0], g_cust_clip[1]);
}

/* ---- 0.44.0: hired workers ("you unlock cooks who you can hire and they work the machine ...
 * and you can see them working") ---------------------------------------------------------------
 *     drug_dealer: WORK S <n> <x> <y> <z> <heading> <model, 16 hex> <dictionary, 8 hex> <clip, 8 hex>
 *     drug_dealer: WORK D <n>
 * n is 1 to MAX_WORK. He is made the way the Plug is, stands where he was put with events
 * blocked, and loops the clip (as the corner crew's idle clips, switch X_ANIM). An S with the
 * same model and place only changes the clip; another place or model makes him again. He
 * does not fight, follow or walk about. */
static uint32_t g_work_clip[MAX_WORK][2];
static bool     g_work_ready[MAX_WORK], g_work_said;
static int      g_work_ticks;

static void handle_work(const char *m) {
    char hex[24];
    float x = 0, y = 0, z = 0, h = 0;
    unsigned dict = 0, clip = 0;
    int n = 0;
    uint64_t model;
    Slot *s;
    if (m[0] == 'D') {
        if (sscanf_s(m + 1, "%d", &n) == 1 && n >= 1 && n <= MAX_WORK) {
            slot_delete(g_work[n - 1]);
            g_work_ready[n - 1] = false;
        }
        return;
    }
    if (m[0] != 'S' || sscanf_s(m + 1, "%d %f %f %f %f %16s %x %x", &n, &x, &y, &z, &h, hex, (unsigned)sizeof hex, &dict, &clip) != 8) return;
    if (n < 1 || n > MAX_WORK || strlen(hex) != 16) return;
    if (!(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0) return;
    s = g_work[n - 1];
    if (g_work_clip[n - 1][0] != dict || g_work_clip[n - 1][1] != clip) {
        g_work_clip[n - 1][0] = dict;
        g_work_clip[n - 1][1] = clip;
        s->act_state = 0;
    }
    if (ped_live(s->ent, s->ent_id) || s->wait > 0) {
        float dx = x - s->pos[0], dy = y - s->pos[1];
        if (s->model == model && dx * dx + dy * dy < 0.25f) return;
        slot_delete(s);
    }
    g_work_ready[n - 1] = false;
    s->act_state = 0;
    slot_spawn(s, x, y, z, h, model);
}

/* Once a second: each worker stands still and loops his clip. */
static void work_tick(void) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    int i;
    if (++g_work_ticks < 43) return;
    g_work_ticks = 0;
    for (i = 0; i < MAX_WORK; i++) {
        Slot *s = g_work[i];
        const uint32_t *clip = g_work_clip[i];
        if (!slot_alive(s) || s->age < 90 || ped_dead(s)) continue;
        if (!g_work_ready[i]) {
            ped_native(s, RVA_NAT_BLOCK_EVENTS, 1, 0, NULL);
            ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
            {   /* 0.47.5: on your side (the game's relationship group), as a bodyguard is: drug_trap's
                 * sweep of people in a trap house leaves your side alone */
                __declspec(align(16)) uint64_t you[2] = { 0, 0 };
                __declspec(align(16)) uint64_t side[4] = { 0 };
                if (you_handle(you) && handle_native(you, RVA_NAT_REL_GROUP_OF, 0, 0, side) && (uint32_t)side[0] != 0)
                    ped_native(s, RVA_NAT_REL_GROUP, (uint32_t)side[0], 0, NULL);
            }
            g_work_ready[i] = true;
            s->act_state = 0;
        }
        if (clip[0] == 0 || !x_on(X_ANIM) || !anim_loaded(clip[0])) continue;
        if (s->act_state == 1) {
            args[0] = s->handle[0]; args[1] = s->handle[1]; args[2] = clip[0]; args[3] = clip[1]; args[4] = 1;
            if (!native_run(RVA_NAT_ANIM_PLAYING, args, ret)) { x_fault(X_ANIM, "asking whether a worker's clip plays"); continue; }
            if (ret[0] & 0xff) continue;
        }
        if (!g_anim_guarded) { g_anim_guarded = true; x_begin(X_ANIM); }
        if (!anim_play(s, clip, true)) { x_fault(X_ANIM, "playing a worker's clip"); continue; }
        ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
        if (!g_work_said) { g_work_said = true; logf_("%s: works (clip %08x %08x; the others follow without a line)", s->who, clip[0], clip[1]); }
        s->act_state = 1;
    }
}

/* ---- 0.25.0: a job in the zone ("many gangsters in the zones and they walk around and do
 * their normal duties") ------------------------------------------------------------------------
 * "CUST Y" and "CUST K" take four more numbers after the idle clip: the job (0 stands where he
 * was put, in his idle clip, as before; 1 walks about), and the zone's middle x y z and how far
 * from it he may go. A walker is given the game's own wander task for an area,
 * TASK::TASK_WANDER_IN_AREA (0x44ca610 reads: the ped, a vector, three floats, a flag: the
 * middle, the radius, the shortest walk and the pause between walks), once he has stood two
 * seconds, and again after each fight. If the call ever faults, "gangsters walking about" is
 * switched off for the session and walkers stand as everybody else does. */
#define RVA_NAT_WANDER_AREA 0x044ca610ull
static bool g_walk_guarded, g_walk_said;

static void job_set(Slot *s, int role, const float *home) {
    s->role = role == 1 && home[3] > 2.0f && home[3] < 200.0f ? 1 : role >= 2 && role <= 5 ? role : 0;     /* 2: a shot caller (0.26.0); 3 a gang's boss, 4 a drive-by rider (0.28.0) */
    s->ride = 0;
    s->buddy = 0;
    s->roaming = false;
    if (s->role == 1) memcpy(s->home, home, sizeof s->home);
    /* 0.55.0, job 6: he walks beside the man in place home[3] (who walks about: job 1) */
    if (role == 6 && home[3] >= 1.0f && home[3] <= (float)MAX_RIVAL) {
        s->role = 6;
        s->buddy = (int)(home[3] + 0.5f);
        memcpy(s->home, home, sizeof s->home);
        s->home[3] = 30.0f;             /* should his friend go: he walks about by himself */
    }
}

/* A walker is sent on his way (once; again after a fight). True when he walks about. */
static bool roam_step(Slot *s) {
    __declspec(align(16)) uint64_t args[16] = { 0 };
    float v[4] = { s->home[0], s->home[1], s->home[2], 0.0f };
    if (s->role != 1 || !x_on(X_WALK)) return false;
    if (s->roaming) return true;
    if (s->age < 90 || s->handle[0] == 0 || s->body_fight) return false;
    if (!g_walk_guarded) { g_walk_guarded = true; x_begin(X_WALK); }
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    memcpy(&args[2], v, sizeof v);
    args[4] = float_bits(s->home[3]);   /* how far from the middle */
    args[5] = float_bits(4.0f);         /* the shortest walk */
    args[6] = float_bits(8.0f);         /* seconds he stands between walks */
    args[7] = 0;
    if (!native_run(RVA_NAT_WANDER_AREA, args, NULL)) { x_fault(X_WALK, "sending a gangster walking about his zone"); return false; }
    ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
    s->roaming = true;
    if (!g_walk_said) {
        g_walk_said = true;
        logf_("%s: walks about the zone (%.0f m round %.1f %.1f; the others follow without a line)", s->who, s->home[3], s->home[0], s->home[1]);
    }
    return true;
}

/* 0.55.0: one who walks beside another of them (job 6). True when he does. */
static bool buddy_step(Slot *s) {
    __declspec(align(16)) uint64_t args[16] = { 0 };
    float off[4] = { 1.0f, 0.2f, 0.0f, 0.0f };
    Slot *b;
    if (s->role != 6 || !x_on(X_WALK)) return false;
    b = s->buddy >= 1 && s->buddy <= MAX_RIVAL ? g_rival[s->buddy - 1] : NULL;
    if (b == NULL || b == s || b->ent == 0 || b->handle[0] == 0 || !ped_live(b->ent, b->ent_id) || ped_dead(b)) {
        if (s->age < 400) return false;         /* his friend may still be on his way into the world */
        s->role = 1;                            /* alone now: he walks about (roam_step) */
        s->roaming = false;
        return false;
    }
    if (s->roaming) return true;
    if (s->age < 90 || b->age < 90 || s->handle[0] == 0 || s->body_fight) return false;
    if (!g_walk_guarded) { g_walk_guarded = true; x_begin(X_WALK); }
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = b->handle[0];
    args[3] = b->handle[1];
    memcpy(&args[4], off, sizeof off);  /* at his side */
    args[6] = float_bits(1.0f);         /* pace: a walk */
    args[7] = (uint64_t)(uint32_t)-1;
    args[8] = float_bits(1.0f);         /* how near he comes */
    args[9] = 1;                        /* and stays with him */
    if (!native_run(RVA_NAT_FOLLOW_OFFSET, args, NULL)) { x_fault(X_WALK, "sending a gangster to walk beside another"); return false; }
    ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
    s->roaming = true;
    if (!g_pair_said) { g_pair_said = true; logf_("%s: walks beside %s (the other pairs follow without a line)", s->who, b->who); }
    return true;
}

static void crew_idle(Slot *s) {
    const uint32_t *loop = g_idle[(s->act - 1) % 3];    /* 0.55.0: 4-6 are 1-3 in talk: a gesture every few seconds */
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (s->age < 90) return;                    /* let him stand a moment first */
    if (s->busy_until != 0) {                   /* 0.56.0: he is handing over to a buyer */
        if ((int32_t)(s->busy_until - g_tick) > 0) return;
        s->busy_until = 0;
        s->act_state = 0;
    }
    if (s->act_state == 2) {                    /* a gesture: over after a few seconds */
        if (--s->act_next > 0) return;
        s->act_state = 0;
    }
    if (!anim_loaded(loop[0])) return;
    if (s->act_state == 1) {
        if (--s->act_next <= 0) {
            const uint32_t *g = g_gest[risk_rand() % 4];
            s->act_next = 6;
            if (x_on(X_ANIM) && anim_loaded(g[0])) {
                if (!anim_play(s, g, false)) { x_fault(X_ANIM, "playing a crew member's gesture"); return; }
                s->act_state = 2;
                s->act_next = 4;
                return;
            }
        }
        args[0] = s->handle[0]; args[1] = s->handle[1]; args[2] = loop[0]; args[3] = loop[1]; args[4] = 1;
        if (!native_run(RVA_NAT_ANIM_PLAYING, args, ret)) { x_fault(X_ANIM, "asking whether an idle clip plays"); return; }
        if (ret[0] & 0xff) return;              /* still in his loop */
    }
    if (!x_on(X_ANIM)) return;
    if (!g_anim_guarded) { g_anim_guarded = true; x_begin(X_ANIM); }
    if (!anim_play(s, loop, true)) { x_fault(X_ANIM, "playing a crew member's idle clip"); return; }
    ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
    if (!g_anim_said) { g_anim_said = true; logf_("%s: idle clip %d asked of the game (the others follow without a line)", s->who, s->act); }
    s->act_state = 1;
    s->act_next = s->act > 3 ? 4 + (int)(risk_rand() % 9) : 15 + (int)(risk_rand() % 30);
}

/* Once a tick. */
/* ---- 0.21.0: "make them react to people attacking them" ------------------------------------
 * Until now a corner's crew stood still (events blocked) unless this mod's own robbers or
 * gangsters were about. Once a second each man of a crew, and each bodyguard, is asked whether
 * a ped has damaged him (and his health is compared with the last look); the game names who
 * (ENTITY::_GET_ENTITY_MOST_RECENT_DAMAGER) and the record is wiped. That ped is fought by the
 * crew of that corner and by your bodyguards with the same routine as the mod's own attackers,
 * until he is dead, 90 m away, or 45 s have gone by without another hit.
 *   - If it is you, nothing happens (0.21.3; until then the crew of that corner came for you).
 *   - During one of the mod's own fights nothing is looked up: the record is only wiped.
 * New commands for this plugin, so they have a switch of their own (X_REACT). */
#define RVA_NAT_DAMAGED_BY_PED  0x03c0d050ull   /* ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED(entity) -> bool */
#define RVA_NAT_LAST_DAMAGER    0x03c0a4c0ull   /* ENTITY::_GET_ENTITY_MOST_RECENT_DAMAGER(entity) -> entity */
#define RVA_NAT_CLEAR_DAMAGE    0x03c063a0ull   /* ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY(entity) */
#define RVA_NAT_IS_A_PED        0x03c0d880ull   /* ENTITY::IS_ENTITY_A_PED(entity) -> bool */
#define RVA_NAT_ARMOUR_SET     0x04bd7a70ull   /* PED::SET_PED_ARMOUR(ped, int) (0.26.0; here for 0.27.0's crews) */
#define CREW_MEN 8                              /* the scripts' numbering: group c has men (c - 1) * 8 + 1 .. 8 (0.27.0; was 5) */
__declspec(align(16)) static Slot g_att = { .who = "the attacker" };
static int  g_att_left;         /* seconds he is still fought */
static int  g_att_group;        /* the corner whose man was hit (0 ..), -1: a bodyguard, -2: you (every crew fights) */
static bool g_react_guarded;

static void react_look(Slot *s, int group, const uint64_t *you, bool quiet) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t who[4] = { 0 };
    int health, i;
    bool hit, is_you;
    if (!x_on(X_REACT) || s->handle[0] == 0) return;
    if (!g_react_guarded) { g_react_guarded = true; x_begin(X_REACT); }
    if (!ped_native(s, RVA_NAT_DAMAGED_BY_PED, 0, 0, ret)) { x_fault(X_REACT, "asking whether a ped was hit"); return; }
    hit = (ret[0] & 0xff) != 0;
    health = ped_health(s);
    if (health >= 0 && s->react_health > 0 && health < s->react_health) hit = true;
    if (health >= 0) s->react_health = health;
    if (!hit) return;
    if (!ped_native(s, RVA_NAT_LAST_DAMAGER, 0, 0, who)) { x_fault(X_REACT, "asking who hit a ped"); return; }
    if (!ped_native(s, RVA_NAT_CLEAR_DAMAGE, 0, 0, NULL)) { x_fault(X_REACT, "wiping a ped's damage record"); return; }
    if (quiet || who[0] == 0) return;
    for (i = 0; i < MAX_CORNER; i++) if (g_corner[i]->handle[0] == who[0] && g_corner[i]->handle[1] == who[1]) return;
    for (i = 0; i < MAX_BODY; i++) if (g_bg[i]->handle[0] == who[0] && g_bg[i]->handle[1] == who[1]) return;
    is_you = who[0] == you[0] && who[1] == you[1];
    /* 0.21.3 ("my crew shouldnt attack me no matter what"; in the game 0.21.2's crew came for
     * you after one hit and killed you): nobody of yours goes for you, whatever you do to him. */
    if (is_you) return;
    memset(ret, 0, sizeof ret);
    if (!handle_native(who, RVA_NAT_IS_A_PED, 0, 0, ret)) { x_fault(X_REACT, "asking what hit a ped"); return; }
    if ((ret[0] & 0xff) == 0) return;
    memset(ret, 0, sizeof ret);
    if (handle_native(who, RVA_NAT_ENTITY_DEAD, 0, 0, ret) && (ret[0] & 0xff) != 0) return;
    if (g_att_left == 0 || g_att.handle[0] != who[0] || g_att.handle[1] != who[1])
        logf_("%s: hit by %s (health %d); %s", s->who, is_you ? "you" : "somebody", health,
              group < 0 ? "your bodyguards go for him" : is_you ? "his crew comes for you" : "his crew and your bodyguards go for him");
    g_att.handle[0] = who[0];
    g_att.handle[1] = who[1];
    g_att.who = is_you ? "you" : "the attacker";
    g_att.blocked = is_you;
    g_att_group = group;
    g_att_left = 45;
}

/* 0.23.1 ("crew members and bodyguards dont actually defend me"): the damage record alone was
 * not enough. Who fights you is now also looked for directly: the ped you are locked on to, the
 * one you are in a fist fight with, and the ped nearest to you within 25 m; any of them who is
 * in combat with you (PED::IS_PED_IN_COMBAT) and is not one of yours is gone for. And the log
 * says what the game answered each time you lose health. */
#define RVA_NAT_IN_COMBAT     0x03cd46a0ull   /* PED::IS_PED_IN_COMBAT(ped, target) -> bool */
#define RVA_NAT_MELEE_TARGET  0x04bcb5b0ull   /* PED::GET_MELEE_TARGET_FOR_PED(ped) -> entity */
#define RVA_NAT_CLOSEST_PED   0x04bca8c0ull   /* PED::GET_CLOSEST_PED(place as 4 floats, radius, 1, 1, out handle, 0, 1, 1, 1) -> bool */
#define RVA_NAT_LOCK_TARGET   0x04501370ull   /* PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY(0, out handle, 0, 1) */
static int g_you_told;
static int      g_you_health;
static uint64_t g_you_who[2];
static bool     g_you_seen;

static bool is_yours(const uint64_t *who) {
    int i;
    for (i = 0; i < MAX_CORNER; i++) if (g_corner[i]->handle[0] != 0 && g_corner[i]->handle[0] == who[0] && g_corner[i]->handle[1] == who[1]) return true;
    for (i = 0; i < MAX_BODY; i++) if (g_bg[i]->handle[0] != 0 && g_bg[i]->handle[0] == who[0] && g_bg[i]->handle[1] == who[1]) return true;
    return false;
}

/* A live ped, not you, not one of yours, within 80 m. */
static bool foe_fit(const uint64_t *who, const uint64_t *you, const float *at) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
    if (who[0] == 0 || (who[0] == you[0] && who[1] == you[1]) || is_yours(who)) return false;
    if (!handle_native(who, RVA_NAT_IS_A_PED, 0, 0, ret)) { x_fault(X_REACT, "asking what hit you"); return false; }
    if ((ret[0] & 0xff) == 0) return false;
    memset(ret, 0, sizeof ret);
    if (handle_native(who, RVA_NAT_ENTITY_DEAD, 0, 0, ret) && (ret[0] & 0xff) != 0) return false;
    return car_coords(who, his) && (his[0] - at[0]) * (his[0] - at[0]) + (his[1] - at[1]) * (his[1] - at[1]) <= 80.0f * 80.0f;
}

static bool fights_you(const uint64_t *who, const uint64_t *you) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    static bool asked;
    args[0] = who[0];
    args[1] = who[1];
    args[2] = you[0];
    args[3] = you[1];
    if (!asked) { asked = true; x_begin(X_FOE); }     /* the first time this one is asked */
    if (!native_run(RVA_NAT_IN_COMBAT, args, ret)) { x_fault(X_FOE, "asking whether a ped fights you"); return false; }
    return (ret[0] & 0xff) != 0;
}

/* 0.24.0 ("MAKE THE CREWS ACTUALLY REACTIVE"): in the game's log the rivals stood still until one
 * of them was hurt, and when you were shot at the game named nobody your crew could go for. Now
 * the plugin watches you: when you fire (PED::IS_PED_SHOOTING, every few ticks) and whom you aim
 * at (free aim, or locked on with a gun in your hand). A rival crew within 45 m of a shot of
 * yours, or one of them you aim at from within 35 m, fights you; whoever you are shooting at,
 * your crews and bodyguards go for too. */
#define RVA_NAT_IS_SHOOTING   0x04bd1930ull   /* PED::IS_PED_SHOOTING(ped) -> bool */
#define RVA_NAT_FREE_AIM_AT   0x044ff1e0ull   /* PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT(0, out handle) -> bool */
static uint32_t g_shot_tick = 0x80000000u;      /* when you were last seen firing */
static uint64_t g_shot_at[2];                   /* the ped you aimed at then, if any */
static uint32_t g_shot_at_tick = 0x80000000u;

/* The ped you aim at: free aim, or locked on with a gun in your hand. */
static bool aim_target(const uint64_t *you, uint64_t *who) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t out[4] = { 0, 0, 0, 0 };
    uint32_t held = 0;
    args[1] = (uint64_t)(uintptr_t)out;
    if (!native_run(RVA_NAT_FREE_AIM_AT, args, ret)) { x_fault(X_SHOT, "asking whom you aim at"); return false; }
    if ((ret[0] & 0xff) && out[0] != 0) { who[0] = out[0]; who[1] = out[1]; return true; }
    if (!x_on(X_FOE)) return false;
    memset(args, 0, sizeof args);
    memset(ret, 0, sizeof ret);
    memset(out, 0, sizeof out);
    args[1] = (uint64_t)(uintptr_t)out;
    args[3] = 1;
    if (!native_run(RVA_NAT_LOCK_TARGET, args, ret) || !(ret[0] & 0xff) || out[0] == 0) return false;
    memset(args, 0, sizeof args);
    {
        __declspec(align(16)) uint64_t w[2] = { 0, 0 };
        args[0] = you[0];
        args[1] = you[1];
        args[2] = (uint64_t)(uintptr_t)w;
        if (native_run(RVA_NAT_HELD_WEAPON, args, ret)) held = (uint32_t)w[0];
    }
    if (!is_gun(held)) return false;
    who[0] = out[0];
    who[1] = out[1];
    return true;
}

/* Every few ticks: are you firing, and at whom? */
static void shot_watch(const uint64_t *you) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t who[2] = { 0, 0 };
    static bool guarded;
    static uint32_t last;
    if (!x_on(X_SHOT) || last == g_tick) return;
    last = g_tick;
    if (!guarded) { guarded = true; x_begin(X_SHOT); }
    if (!handle_native(you, RVA_NAT_IS_SHOOTING, 0, 0, ret)) { x_fault(X_SHOT, "asking whether you fire"); return; }
    if (!(ret[0] & 0xff)) return;
    g_shot_tick = g_tick;
    if (aim_target(you, who) && who[0] != 0) {
        g_shot_at[0] = who[0];
        g_shot_at[1] = who[1];
        g_shot_at_tick = g_tick;
    }
}
static bool shot_lately(uint32_t ticks) { return g_tick - g_shot_tick < ticks; }

/* Somebody who is fighting you, found without the damage record: how he was found, or NULL. */
static const char *you_foe(const uint64_t *you, const float *at, uint64_t *who) {
    __declspec(align(16)) uint64_t args[12] = { 0 };
    __declspec(align(16)) uint64_t out[2] = { 0, 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) float place[4] = { at[0], at[1], at[2], 0 };
    static bool guarded;
    if (!x_on(X_FOE)) return NULL;
    if (!guarded) { guarded = true; x_begin(X_FOE); }
    args[1] = (uint64_t)out;
    args[3] = 1;
    if (!native_run(RVA_NAT_LOCK_TARGET, args, ret)) { x_fault(X_FOE, "asking whom you are locked on to"); return NULL; }
    if ((ret[0] & 0xff) && foe_fit(out, you, at) && fights_you(out, you)) { who[0] = out[0]; who[1] = out[1]; return "you are locked on to him"; }
    if (!x_on(X_FOE) || !x_on(X_REACT)) return NULL;
    memset(ret, 0, sizeof ret);
    if (!handle_native(you, RVA_NAT_MELEE_TARGET, 0, 0, ret)) { x_fault(X_FOE, "asking whom you are fighting"); return NULL; }
    if (foe_fit(ret, you, at) && fights_you(ret, you)) { who[0] = ret[0]; who[1] = ret[1]; return "you are in a fist fight with him"; }
    if (!x_on(X_FOE) || !x_on(X_REACT)) return NULL;
    memset(args, 0, sizeof args);
    memset(ret, 0, sizeof ret);
    out[0] = out[1] = 0;
    memcpy(args, place, 16);
    args[2] = float_bits(25.0f);
    args[3] = 1;
    args[4] = 1;
    args[5] = (uint64_t)out;
    args[7] = 1;
    args[8] = 1;
    args[9] = 1;
    if (!native_run(RVA_NAT_CLOSEST_PED, args, ret)) { x_fault(X_FOE, "asking for the ped nearest to you"); return NULL; }
    if ((ret[0] & 0xff) && foe_fit(out, you, at) && fights_you(out, you)) { who[0] = out[0]; who[1] = out[1]; return "the nearest one"; }
    if (x_on(X_SHOT) && g_tick - g_shot_at_tick < 90 && foe_fit(g_shot_at, you, at)) {       /* 0.24.0 */
        who[0] = g_shot_at[0];
        who[1] = g_shot_at[1];
        return "you are shooting at him";
    }
    return NULL;
}

/* Once a look: has somebody hurt you (0.21.2), or is somebody fighting you (0.23.1)? Your
 * crews that are there and your bodyguards go for him. */
static void react_you(const uint64_t *you, const float *at, bool quiet) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t who[4] = { 0 };
    const char *how = NULL;
    int health, was = g_you_health;
    bool hit, fresh;
    if (!x_on(X_REACT)) return;
    if (!g_react_guarded) { g_react_guarded = true; x_begin(X_REACT); }
    if (!handle_native(you, RVA_NAT_ENTITY_HEALTH, 0, 0, ret)) { x_fault(X_REACT, "asking for your health"); return; }
    health = (int)(int32_t)ret[0];
    if (!handle_native(you, RVA_NAT_LAST_DAMAGER, 0, 0, who)) { x_fault(X_REACT, "asking who hit you"); return; }
    hit = g_you_health > 0 && health < g_you_health;
    fresh = g_you_seen && who[0] != 0 && (who[0] != g_you_who[0] || who[1] != g_you_who[1]);
    g_you_health = health;
    g_you_who[0] = who[0];
    g_you_who[1] = who[1];
    g_you_seen = true;
    if (g_you_told > 0) g_you_told--;
    if (quiet) return;
    if ((hit || fresh) && foe_fit(who, you, at)) how = "the game names him as who hurt you";
    else if (x_on(X_REACT)) {
        if (hit && g_you_told == 0) {
            g_you_told = 5;
            logf_("you lost health (%d to %d): as who did it the game names %s", was, health, who[0] == 0 ? "nobody"
                  : who[0] == you[0] && who[1] == you[1] ? "you yourself" : is_yours(who) ? "one of yours" : "nobody your people can go for");
        }
        how = you_foe(you, at, who);
    }
    if (how == NULL || !x_on(X_REACT)) return;
    if (is_yours(who)) return;      /* never one of yours ("my crew shouldnt attack me no matter what": nor each other) */
    if (g_att_left == 0 || g_att.handle[0] != who[0] || g_att.handle[1] != who[1])
        logf_("somebody is after you (%s; your health %d): your crew and your bodyguards go for him", how, health);
    g_att.handle[0] = who[0];
    g_att.handle[1] = who[1];
    g_att.who = "whoever is after you";
    g_att.blocked = false;
    g_att_group = -2;
    g_att_left = 45;
}

/* Once a second while somebody is fought for hitting one of yours. */
static void react_keep(const float *at) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
    const float *from = at;
    const char *why = NULL;
    int i;
    for (i = 0; g_att_group >= 0 && i < CREW_MEN && g_att_group * CREW_MEN + i < MAX_CORNER; i++)
        if (g_corner[g_att_group * CREW_MEN + i]->ent != 0) { from = g_corner[g_att_group * CREW_MEN + i]->pos; break; }
    if (--g_att_left <= 0) why = "45 seconds without another hit";
    else if (handle_native(g_att.handle, RVA_NAT_ENTITY_DEAD, 0, 0, ret) && (ret[0] & 0xff) != 0) why = "he is dead";
    else if (!car_coords(g_att.handle, his)) why = "he is gone";
    else if ((his[0] - from[0]) * (his[0] - from[0]) + (his[1] - from[1]) * (his[1] - from[1]) > 90.0f * 90.0f) why = "he is 90 m away";
    if (why == NULL) return;
    logf_("hitting back at %s is over: %s", g_att.who, why);
    g_att_left = 0;
    g_att.handle[0] = g_att.handle[1] = 0;
}

static void body_step(void) {
    __declspec(align(16)) uint64_t you[2] = { 0, 0 };
    __declspec(align(16)) float at[4] = { 0, 0, 0, 0 };
    Slot *foes[MAX_FOES + 2 + MAX_DLG + MAX_RIVAL], *att[1] = { &g_att };
    int i, n;
    bool any = false, slow, hit;
    if (g_state != 1) return;
    for (i = 0; i < MAX_BODY; i++) { slot_step(g_bg[i]); if (g_bg[i]->ent != 0) any = true; }
    if (g_tick % 5 != 2) return;
    slow = g_tick % 40 == 2;
    for (i = 0; i < MAX_CORNER; i++) if (g_corner[i]->ent != 0) any = true;
    if (!any || !x_on(X_BODY)) return;
    if (!you_handle(you) || !car_coords(you, at)) return;
    shot_watch(you);                                                            /* 0.24.0 */
    n = body_threats(foes);
    if (slow && x_on(X_REACT)) {                                                /* 0.21.0 */
        for (i = 0; i < MAX_CORNER; i++)
            if (slot_alive(g_corner[i])) react_look(g_corner[i], i / CREW_MEN, you, n > 0);     /* (a man just killed too) */
        for (i = 0; i < MAX_BODY; i++)
            if (slot_alive(g_bg[i]) && g_bg[i]->body_set) react_look(g_bg[i], -1, you, n > 0);
        react_you(you, at, n > 0);                                              /* 0.21.2 */
        if (g_att_left > 0) react_keep(at);
    }
    hit = n == 0 && g_att_left > 0 && x_on(X_REACT);
    for (i = 0; i < MAX_BODY; i++) {
        Slot *s = g_bg[i];
        if (slow) body_keep(s, i, you, at, n > 0 || (hit && !g_att.blocked));
        if (!slot_alive(s) || !s->body_set || !x_on(X_BODY)) continue;
        if (n > 0) ally_fight(s, i, you, foes, n);
        else if (hit && !g_att.blocked) ally_fight(s, 0, you, att, 1);
        else ally_rest(s, false, i, you);
    }
    for (i = 0; i < MAX_CORNER && x_on(X_BODY); i++) {
        Slot *s = g_corner[i];
        if (!slot_alive(s)) continue;
        if ((s->kit & 2) && !s->buffed && s->handle[0] != 0 && s->age >= 10) {     /* 0.27.0: armour bought for him */
            s->buffed = true;
            if (ped_native(s, RVA_NAT_ARMOUR_SET, 100, 0, NULL)) logf_("%s: armour 100", s->who);
            else x_fault(X_BODY, "giving a crew man his armour");
        }
        if (slow && ped_dead(s)) { logf_("%s: he is dead", s->who); slot_leave(s, false); continue; }
        if (n > 0) { if (!ped_dead(s)) ally_fight(s, i, you, foes, n); }
        else if (hit && (g_att_group == -2 || i / CREW_MEN == g_att_group)) { if (!ped_dead(s)) ally_fight(s, 0, you, att, 1); }
        else ally_rest(s, true, i, you);
    }
    for (i = 0; i < MAX_CORNER && slow && n == 0; i++) {       /* 0.20.0; 0.25.0 walkers */
        Slot *s = g_corner[i];
        if (!slot_alive(s) || s->handle[0] == 0 || s->body_fight || ped_dead(s) || roam_step(s)) continue;
        if (s->act > 0 && x_on(X_ANIM)) crew_idle(s);
    }
}

/* "CUST J", "CUST G", "CUST U". */
static void body_cmd(const char *m) {
    char hex[24];
    float x = 0, y = 0, z = 0, heading = 0;
    uint64_t model;
    Slot *s;
    int i, n = -1;
    if (sscanf_s(m + 1, "%d", &n) != 1 || n < 0 || n > MAX_BODY) return;
    if (m[0] == 'U') {
        for (i = 0; i < MAX_BODY; i++) {
            if (n != 0 && i != n - 1) continue;
            s = g_bg[i];
            g_body_dead[i] = false;
            if (s->wait > 0) { s->wait = 0; slot_release_model(s); }
            if (slot_alive(s)) {
                ped_native(s, RVA_NAT_GROUP_LEAVE, 0, 0, NULL);
                ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
                if (s->body_car) s->riding = true;      /* out of the car first */
            }
            slot_leave(s, true);
            s->body_set = false;
        }
        return;
    }
    if (n < 1 || !x_on(X_BODY) || g_cust.blocked || cust_off()) return;
    s = g_bg[n - 1];
    if (g_body_dead[n - 1] || s->wait > 0) return;
    if (m[0] == 'J') {
        Slot *c = g_hire_slot >= 0 && g_hire_slot < MAX_CORNER ? g_corner[g_hire_slot] : NULL;
        if (c == NULL || !slot_alive(c) || ped_dead(c) || slot_alive(s)) { logf_("%s: nobody to take on (he is made near you instead)", s->who); return; }
        s->ent = 0;
        slot_trade(c, s);
        s->body_set = false;
        g_look[g_hire_slot].outfit = 0;         /* 0.21.0: his place on the corner goes to somebody else */
        g_hire_slot = -1;
        logf_("%s: a man of your corner crew is your bodyguard now", s->who);
        return;
    }
    if (sscanf_s(m + 1, "%d %f %f %f %f %16s", &n, &x, &y, &z, &heading, hex, (unsigned)sizeof hex) != 6 || strlen(hex) != 16) return;
    if (!(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0) return;
    if (slot_alive(s)) {
        __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
        float dx, dy;
        if (s->body_fight || s->body_looks < 20 || !car_coords(s->handle, his)) return;
        dx = his[0] - x; dy = his[1] - y;
        if (dx * dx + dy * dy < 150.0f * 150.0f) return;
        logf_("%s: left 150 m behind: he is back with you", s->who);
        ped_native(s, RVA_NAT_GROUP_LEAVE, 0, 0, NULL);
        slot_delete(s);
    } else if (s->ent != 0 && ped_live(s->ent, s->ent_id)) {
        /* He is there but cannot be told anything (no script handle): not left standing. */
        slot_delete(s);
        slot_failed(s, "he has no script handle");
        if (s->failures >= slot_max_failures(s)) return;
    }
    s->ent = 0;                 /* (not counted as the game removing him: that is no fault of his) */
    s->handle[0] = s->handle[1] = 0;
    s->body_set = false;
    slot_spawn(s, x, y, z, heading, model);
}

/* ---- 0.22.0: rival corners ("i want enemy corners around the map which i can raid and take
 * from them and steal there drugs") ------------------------------------------------------------
 * The scripts keep the corners (where, whose, what they hold); this makes the four men of the
 * one you are near and says how the raid goes.
 *   "CUST Y <n 1-4> <x> <y> <z> <heading> <model> [clip]"   rival n stands there (as "CUST K")
 *   "CUST Z"                                                they go (the living walk off)
 * They stand as a crew of yours does (still, an idle clip) and leave you alone until you or
 * one of yours hurts one of them: then all of them are armed and sent at you, and your own
 * crew and bodyguards fight them (body_threats). Key codes for the scripts:
 *   0xD3  down while this works            0xD4  down while they are fighting you
 *   0xD5  down while every one of them made is dead
 *   0xD6, 0xD7, 0xD8, 0xB8   down once you have stood at the body of rival 1, 2, 3, 4
 * (His share of what the corner held is the scripts' to give: as with a robber, walking up to
 * the body is what counts.) */
#define VK_RIVAL_ALIVE 0xD3
#define VK_RIVAL_HOT   0xD4
#define VK_RIVAL_CLEAR 0xD5
#define RIVAL_FAR      100.0f      /* 0.47.4: metres from you: a rival this far off does not hold the corner */
static bool g_rival_guarded;

/* ---- 0.54.0 (set 191: "street warnings": sell on a gang's block and you are told to leave,
 * then robbed, then shot; "no instant war for one punch") ----------------------------------
 *   "CUST p <place> <1 | 2 | 0>"   that man walks up to you (1), comes at you with his gun on
 *                                  you (2), or lets it be (0)
 * Key codes: 0xE3 down while this works, 0xE4 down while a man holding you up is within
 * PRESS_NEAR m of you, 0xE6 down while it is a fist fight.
 * A fist fight: hurt one of them yourself with nothing in your hand and only those within
 * SCUF_NEAR m come for you, unarmed. It becomes the gun fight (g_rival_hot) when one dies, a
 * second one is knocked out, you fire or aim near them, or you hit one with a weapon. */
#define VK_CREW_BIG   0xEC   /* 0.55.0: down while this plugin has 44 places (the dead count's sixth bit is 0xEA) */
#define VK_PRESS_ON   0xE3
#define VK_PRESS_HELD 0xE4
#define VK_SCUFFLE    0xE6
#define PRESS_NEAR    6.0f
#define SCUF_NEAR     18.0f
static int  g_press_want[MAX_RIVAL], g_press[MAX_RIVAL];
static bool g_fists[MAX_RIVAL];
static bool g_press_held, g_scuffle, g_hurt_you;
static int  g_scuf_out;

static void press_reset(void) {
    memset(g_press_want, 0, sizeof g_press_want);
    memset(g_press, 0, sizeof g_press);
    memset(g_fists, 0, sizeof g_fists);
    g_press_held = g_scuffle = false;
    g_scuf_out = 0;
}

static void press_cmd(const char *m) {
    int n = 0, mode = 0;
    if (sscanf_s(m + 1, "%d %d", &n, &mode) != 2 || n < 1 || n > MAX_RIVAL || mode < 0 || mode > 2) return;
    g_press_want[n - 1] = mode;         /* rival_step does it */
}

/* Is anything in your hand? (Not known: yes, as before this.) */
static bool you_armed(const uint64_t *you) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t out[2] = { 0, 0 };
    args[0] = you[0];
    args[1] = you[1];
    args[2] = (uint64_t)(uintptr_t)out;
    if (!native_run(RVA_NAT_HELD_WEAPON, args, ret)) return true;
    return (uint32_t)out[0] != 0 && (uint32_t)out[0] != HASH_UNARMED;
}

/* One of them, while they are not fighting you with guns: true when this has him. */
static bool press_step(Slot *s, int i, const uint64_t *you, const float *at) {
    __declspec(align(16)) uint64_t args[16] = { 0 };
    float p[4] = { 0, 0, 0, 0 }, d2;
    int want = g_press_want[i];
    if (g_fists[i]) return true;
    if (!g_scuffle && want == 0 && g_press[i] == 0) return false;
    if (s->role == 4 || s->role == 5 || s->handle[0] == 0 || s->age < 30 || !x_on(X_RISK)) return false;
    if (!car_coords(s->handle, p)) return g_press[i] != 0;
    d2 = (p[0] - at[0]) * (p[0] - at[0]) + (p[1] - at[1]) * (p[1] - at[1]);
    if (g_scuffle) {
        g_press_want[i] = g_press[i] = 0;
        if (s->gun != 0 || d2 > SCUF_NEAR * SCUF_NEAR) return false;
        x_begin(X_RISK);
        g_fists[i] = true;
        s->body_fight = true;
        s->roaming = false;
        ped_native(s, RVA_NAT_BLOCK_EVENTS, 0, 0, NULL);
        foe_attack(s, you);
        logf_("%s: comes for you with his fists", s->who);
        return true;
    }
    if (want == g_press[i]) {
        if (want == 2) {
            if (s->gun == 0 && s->press_looks++ % 9 == 8 && s->press_looks < 40) {   /* got no gun: again, as in a robbery */
                x_begin(X_RISK);
                if (foe_arm(s) && x_on(X_RISK)) foe_aim(s, you);
            }
            if (s->gun != 0) {
                if (s->gun_looks < 60 && g_x_guard < 60) x_begin(X_RISK);
                if (x_on(X_RISK)) foe_gun_keep(s, you, true);
            }
            if (d2 < PRESS_NEAR * PRESS_NEAR && fabsf(p[2] - at[2]) < 3.0f) g_press_held = true;
        }
        return want != 0;
    }
    x_begin(X_RISK);
    if (!ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL)) {
        x_fault(X_RISK, "a gang's man told to come up to you");
        g_press_want[i] = g_press[i];
        return g_press[i] != 0;
    }
    s->roaming = false;                 /* one who walks his zone does so again afterwards (roam_step) */
    s->press_looks = 0;
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    if (want == 1) {
        float off[4] = { 0.0f, 1.8f, 0.0f, 0.0f };
        args[2] = you[0];
        args[3] = you[1];
        memcpy(&args[4], off, sizeof off);  /* in front of you */
        args[6] = float_bits(1.0f);         /* pace: a walk */
        args[7] = (uint64_t)(uint32_t)-1;
        args[8] = float_bits(1.5f);         /* how near he comes */
        args[9] = 0;                        /* and no further */
        if (!native_run(RVA_NAT_FOLLOW_OFFSET, args, NULL) || !ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL))
            x_fault(X_RISK, "a gang's man walking up to you");
    } else if (want == 2) {
        if (s->gun == 0) foe_arm(s);
        s->gun_seen = false;
        s->gun_looks = 0;
        if (x_on(X_RISK)) foe_aim(s, you);
    } else if (s->gun != 0) {               /* let be: the gun goes away */
        args[2] = HASH_UNARMED;
        args[3] = 1;
        args[7] = 4;
        if (!native_run(RVA_NAT_CURRENT_WEAPON, args, NULL)) x_fault(X_RISK, "a gang's man putting his gun away");
        s->gun_seen = false;
        s->gun_looks = 0;
    }
    g_press[i] = want;
    logf_("%s: %s (0.54.0)", s->who, want == 1 ? "walks up to you" : want == 2 ? "holds you up" : "lets you be");
    return want != 0;
}

static void rival_cmd(const char *m) {
    char hex[24];
    float x = 0, y = 0, z = 0, heading = 0, home[4] = { 0, 0, 0, 0 };
    uint64_t model;
    int i, n = 0, act = 0, got, role = 0;
    if (m[0] == 'Z' && m[1] == ' ' && m[2] == '1') {
        /* 0.55.0, "CUST Z 1": the living give up and walk off; the dead stay where they lie, and
         * stay counted (a block won with some of its men still standing). */
        for (i = 0; i < MAX_RIVAL; i++) {
            Slot *s = g_rival[i];
            if (s->ent != 0 && ped_live(s->ent, s->ent_id) && !ped_dead(s)) {
                if (s->handle[0] != 0) ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
                slot_leave(s, true);
            } else if (s->wait > 0) slot_leave(s, false);
        }
        g_rival_hot = false;
        press_reset();
        logf_("rivals: the living walk off (0.55.0)");
        return;
    }
    if (m[0] == 'Z') {
        int gone = 0, walk = 0, left = 0;
        g_leave_quiet = true;
        for (i = 0; i < MAX_RIVAL; i++) {
            Slot *s = g_rival[i];
            if (s->ent != 0) {
                bool live = ped_live(s->ent, s->ent_id), dead = ped_dead(s);
                /* 0.58.5: far from you he is taken away at once (see far_from_you) */
                if (live && !dead && far_from_you(s->handle, LEAVING_FAR)) { slot_gone(s); gone++; }
                else { slot_leave(s, !dead); if (live) { if (dead) left++; else walk++; } }
            }
            else if (s->wait > 0) slot_leave(s, false);
            g_rival_done[i] = g_rival_dead[i] = g_rival_spared[i] = false;
        }
        g_leave_quiet = false;
        if (gone + walk + left > 0)
            logf_("rivals: sent off: %d far from you taken away at once, %d walking off, %d left where they lie (0.58.5)", gone, walk, left);
        g_rival_hot = g_rival_clear = false;
        g_gang_asked = 0;                   /* 0.56.0: other men next time */
        g_gang_boss = 0;
        press_reset();
        return;
    }
    /* 0.23.1, "CUST B": they have come to fight (a gang taking its corner back): no waiting to be hurt. */
    if (m[0] == 'B') { g_rival_hot = true; logf_("rivals: they have come to fight"); return; }
    got = sscanf_s(m + 1, "%d %f %f %f %f %16s %d %d %f %f %f %f", &n, &x, &y, &z, &heading, hex, (unsigned)sizeof hex, &act,
                   &role, &home[0], &home[1], &home[2], &home[3]);
    if (got < 6 || n < 1 || n > MAX_RIVAL || strlen(hex) != 16) return;
    if (!(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0 || g_cust.blocked || cust_off() || !x_on(X_RIVAL)) return;
    if (g_rival[n - 1]->ent != 0) return;                   /* he is there, alive or dead */
    g_rival[n - 1]->act = got >= 7 && act >= 1 && act <= 6 ? act : 0;      /* 0.55.0: 4-6 */
    job_set(g_rival[n - 1], got >= 8 ? role : 0, home);     /* 0.25.0; 0.28.0: a job without a home (the shot caller's line has 8) */
    if (g_rival_dead[n - 1]) return;                        /* he was killed on this visit */
    g_rival_done[n - 1] = false;
    slot_spawn(g_rival[n - 1], x, y, z, heading, model);
}

/* Once a second while they stand: has one of them been hurt by you or yours? */
/* 0.58.6: no ped is named for what hurt him (a car, a fire, a blast, a fall). Yours when you
 * are within 30 m of him and sit in a vehicle (you ran him over) or fired a moment ago. */
static bool no_ped_yours(const Slot *s, const uint64_t *you, const float *at) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if ((s->pos[0] - at[0]) * (s->pos[0] - at[0]) + (s->pos[1] - at[1]) * (s->pos[1] - at[1]) >= 30.0f * 30.0f) return false;
    if (shot_lately(15 * 43)) return true;
    return handle_native(you, RVA_NAT_IN_ANY_VEHICLE, 0, 0, ret) && (ret[0] & 0xff) != 0;
}
static bool rival_hurt(Slot *s, const uint64_t *you, const float *at) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t who[4] = { 0 };
    int health, i;
    bool hit;
    if (!ped_native(s, RVA_NAT_DAMAGED_BY_PED, 0, 0, ret)) { x_fault(X_RIVAL, "asking whether a rival was hit"); return false; }
    hit = (ret[0] & 0xff) != 0;
    health = ped_health(s);
    if (health >= 0 && s->react_health > 0 && health < s->react_health) hit = true;
    if (health >= 0) s->react_health = health;
    if (!hit) return false;
    if (!ped_native(s, RVA_NAT_LAST_DAMAGER, 0, 0, who)) { x_fault(X_RIVAL, "asking who hit a rival"); return false; }
    if (!ped_native(s, RVA_NAT_CLEAR_DAMAGE, 0, 0, NULL)) { x_fault(X_RIVAL, "wiping a rival's damage record"); return false; }
    g_hurt_you = who[0] == you[0] && who[1] == you[1];     /* 0.54.0: you yourself, with your hands perhaps */
    if (g_hurt_you) return true;
    for (i = 0; i < MAX_CORNER; i++) if (g_corner[i]->handle[0] != 0 && g_corner[i]->handle[0] == who[0] && g_corner[i]->handle[1] == who[1]) return true;
    for (i = 0; i < MAX_BODY; i++) if (g_bg[i]->handle[0] != 0 && g_bg[i]->handle[0] == who[0] && g_bg[i]->handle[1] == who[1]) return true;
    /* Run over, burnt, blown up: no ped did it. 0.58.6 (the user: "the gang members attack me
     * even when I'm not aggro to them ... people who are playing my mod keep reporting"): it was
     * you only when you could have done it (no_ped_yours); before, standing within 30 m of a man
     * the traffic ran over made it yours. */
    memset(ret, 0, sizeof ret);
    if (who[0] == 0 || (handle_native(who, RVA_NAT_IS_A_PED, 0, 0, ret) && (ret[0] & 0xff) == 0))
        return no_ped_yours(s, you, at);
    return false;
}

/* 0.58.6: one of them is found dead or knocked out while no fight is on: was it you or yours?
 * His damage record is read as rival_hurt reads it, and left as it is. A man the traffic, the
 * police or anyone else put down is nobody's business: the others stay as they are and he is
 * not counted as one you put down. (Before: any man dead or knocked out, by whatever, sent
 * the whole crew at you; seen in the user's log, "rival 40: knocked out: counts as down" seconds
 * after his crew was made.) */
static bool rival_blame(Slot *s, const uint64_t *you, const float *at) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t who[4] = { 0 };
    int i;
    if (!ped_native(s, RVA_NAT_LAST_DAMAGER, 0, 0, who)) return true;      /* it cannot be told: as before */
    if (who[0] == you[0] && who[1] == you[1]) return true;
    for (i = 0; i < MAX_CORNER; i++) if (g_corner[i]->handle[0] != 0 && g_corner[i]->handle[0] == who[0] && g_corner[i]->handle[1] == who[1]) return true;
    for (i = 0; i < MAX_BODY; i++) if (g_bg[i]->handle[0] != 0 && g_bg[i]->handle[0] == who[0] && g_bg[i]->handle[1] == who[1]) return true;
    if (who[0] == 0 || (handle_native(who, RVA_NAT_IS_A_PED, 0, 0, ret) && (ret[0] & 0xff) == 0))
        return no_ped_yours(s, you, at);
    return false;                                                           /* somebody else did it */
}

/* 0.24.0: a shot of yours near them, or one of them you aim at. */
static const char *rival_provoked(const uint64_t *you, const float *at) {
    __declspec(align(16)) uint64_t who[2] = { 0, 0 };
    float best = 1.0e12f, d;
    int i;
    for (i = 0; i < MAX_RIVAL; i++) {
        Slot *s = g_rival[i];
        if (!slot_alive(s) || ped_dead(s)) continue;
        d = (s->pos[0] - at[0]) * (s->pos[0] - at[0]) + (s->pos[1] - at[1]) * (s->pos[1] - at[1]);
        if (d < best) best = d;
    }
    if (best > 45.0f * 45.0f) return NULL;
    shot_watch(you);
    /* 0.58.6: a shot of yours is theirs to answer within 20 m of one of them (was 45: a shot at a
     * robber anywhere on their block), and aiming only with a weapon in your hand (locking on
     * with empty hands is how you talk to them). */
    if (best <= 20.0f * 20.0f && shot_lately(12)) return "you fired near them";
    if (best > 35.0f * 35.0f || !x_on(X_SHOT) || !you_armed(you)) return NULL;
    for (i = 0; i < MAX_RIVAL; i++)         /* the aim check the robbers' and dealers' code uses (seen working) */
        if (slot_alive(g_rival[i]) && !ped_dead(g_rival[i]) && you_aim_at(g_rival[i])) return "you aimed at one of them";
    if (aim_target(you, who))
        for (i = 0; i < MAX_RIVAL; i++)
            if (g_rival[i]->handle[0] != 0 && g_rival[i]->handle[0] == who[0] && g_rival[i]->handle[1] == who[1]) return "you locked on to one of them with a gun";
    return NULL;
}

/* ---- 0.26.0: phase 2 ("start phaser 2"): a zone is hard to take ----------------------------
 * The scripts send the zone's backup into places 13 to 23 while you fight (they are sent at you
 * at once, as all are while the fight is on), and its shot caller ("CUST Y ... job 2") into
 * place 24 once the rest are dead. He gets three times the health and full armour:
 *   ENTITY::SET_ENTITY_MAX_HEALTH 0x3c14790 (entity, int), ENTITY::SET_ENTITY_HEALTH 0x3c13be0
 *   (entity, int, source entity, flag, flag), PED::SET_PED_ARMOUR 0x4bd7a70 (ped, int), read
 *   from the handlers. The counts on the key codes have a fifth bit: 0x3E bodies, 0x3F dead. */
#define RVA_NAT_MAX_HEALTH_GET 0x03c0a3e0ull   /* ENTITY::GET_ENTITY_MAX_HEALTH(entity) -> int */
#define RVA_NAT_MAX_HEALTH_SET 0x03c14790ull
#define RVA_NAT_HEALTH_SET     0x03c13be0ull
#define RVA_NAT_ARMOUR_SET     0x04bd7a70ull
static void boss_buff(Slot *s) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    int most = 0;
    s->buffed = true;
    if (ped_native(s, RVA_NAT_MAX_HEALTH_GET, 0, 0, ret)) most = (int)(int32_t)ret[0];
    if (most <= 0 || most > 5000) most = ped_health(s);
    if (most <= 0 || most > 5000) most = 200;
    if (!ped_native(s, RVA_NAT_MAX_HEALTH_SET, (uint64_t)(uint32_t)(most * (s->role == 3 ? 6 : 3)), 0, NULL)
        || !ped_native(s, RVA_NAT_HEALTH_SET, (uint64_t)(uint32_t)(most * (s->role == 3 ? 6 : 3)), 0, NULL)
        || !ped_native(s, RVA_NAT_ARMOUR_SET, 100, 0, NULL)) { x_fault(X_RIVAL, "giving the shot caller his health"); return; }
    if (s->role == 3) ped_native(s, RVA_NAT_ACCURACY, 60, 0, NULL);
    logf_("%s: %s: health %d (was %d), armour 100", s->who, s->role == 3 ? "the gang's boss" : "the shot caller", ped_health(s), most);
}

/* ---- 0.28.0: phase 4c, a gang's drive-by ----------------------------------------------------
 * "CUST A <x> <y> <z> <heading>": their car at that spot on the road (one of the guards' SUVs);
 * "CUST A 0": done with it (it is removed once you are 150 m from it). The men are rivals sent
 * with job 4 ("CUST Y ... 4 ..."): once the fight is on they get into it (driver first) with the
 * get-in command your customers use, and fight from it: the game's combat with UseVehicle (115),
 * DoDrivebys (61) and LeaveVehicles (75) on (Combat__Attribute__Enum, b930.json, by name hash).
 * No car within 20 s: they come on foot. Job 3: a gang's boss, six times the health and armour. */
static void drive_cmd(const char *m) {
    float x = 0, y = 0, z = 0, heading = 0;
    uint32_t first = risk_rand();
    uint64_t model = 0;
    int k;
    if (sscanf_s(m + 1, "%f %f %f %f", &x, &y, &z, &heading) != 4) { g_drive_done = true; logf_("drive-by: over"); return; }
    if (!x_on(X_CAR) || !(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    for (k = 0; k < 4 && model == 0; k++)
        if (model_known(g_crew_cars[(first + (uint32_t)k) % 4])) model = g_crew_cars[(first + (uint32_t)k) % 4];
    if (model == 0) { logf_("drive-by: the game knows none of the cars"); return; }
    g_c = &g_car_drive;
    if (g_car.failures >= 3) {
        if (!g_car.told) { g_car.told = true; logf_("drive-by: no car this session: they come on foot"); }
    } else if (g_car.wait <= 0 && g_car.look <= 0) {
        if (g_car.ent != 0 && car_live()) car_delete();
        g_drive_done = false;
        g_car.ent = 0;
        g_car.model = model;
        g_car.door = -1;
        g_car.pos[0] = x; g_car.pos[1] = y; g_car.pos[2] = z;
        g_car.heading = heading;
        logf_("drive-by: their car is asked for at %.1f %.1f %.1f", x, y, z);
        car_ask();
    }
    g_c = &g_car_plug;
}

/* A rider, once the fight is on. True when he fights the usual way (from the car or on foot). */
static bool drive_board(Slot *s, const uint64_t *you) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    int i, n = 0;
    if (s->ride >= 2) return true;
    if (s->ride == 0) {
        bool ready;
        g_c = &g_car_drive;
        ready = g_car.ent != 0 && !g_drive_done && car_live();
        g_c = &g_car_plug;
        if (!ready) {
            if (s->age < 20 * 43) return false;
            s->ride = 2;
            logf_("%s: no car: he comes on foot", s->who);
            return true;
        }
        for (i = 0; i < MAX_RIVAL; i++) if (g_rival[i] != s && g_rival[i]->role == 4 && g_rival[i]->ride > 0) n++;
        if (s->gun == 0) foe_arm(s);
        args[0] = s->handle[0];
        args[1] = s->handle[1];
        args[2] = g_car_drive.handle[0];
        args[3] = g_car_drive.handle[1];
        args[4] = 20000;
        args[5] = (uint64_t)(uint32_t)(n == 0 ? -1 : n - 1);    /* the driver first */
        args[6] = float_bits(3.0f);         /* a run */
        args[7] = 1;
        s->ride = 1;
        s->ride_t = g_tick;
        s->body_fight = true;
        if (!native_run(RVA_NAT_ENTER_VEHICLE, args, NULL) || !ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL)) {
            x_fault(X_RIVAL, "telling a drive-by man to get into the car");
            s->ride = 2;
            s->body_fight = false;
            return true;
        }
        logf_("%s: gets into the drive-by car, seat %d", s->who, n == 0 ? -1 : n - 1);
        return false;
    }
    if (!(ped_native(s, RVA_NAT_IN_ANY_VEHICLE, 0, 0, ret) && (ret[0] & 0xff) != 0) && g_tick - s->ride_t < 15 * 43) return false;
    s->ride = 2;
    s->body_fight = false;
    ped_native(s, RVA_NAT_COMBAT_ATTR, 115, 1, NULL);
    ped_native(s, RVA_NAT_COMBAT_ATTR, 61, 1, NULL);
    ped_native(s, RVA_NAT_COMBAT_ATTR, 75, 1, NULL);
    logf_("%s: %s", s->who, (ret[0] & 0xff) != 0 ? "in the car: they come for you" : "not in the car after 15 s: he comes anyway");
    (void)you;
    return true;
}

static void rival_step(void) {
    __declspec(align(16)) uint64_t you[2] = { 0, 0 };
    __declspec(align(16)) float at[4] = { 0, 0, 0, 0 };
    int i, made = 0, alive = 0, dead = 0, loading = 0, up = 0, out = 0, ran = 0;
    bool slow, was_clear = g_rival_clear;
    if (g_state != 1 || g_tick % 5 != 3) return;
    slow = g_tick % 40 == 3;
    for (i = 0; i < MAX_RIVAL; i++) {
        Slot *s = g_rival[i];
        if (s->ent != 0 && s->wait == 0 && !ped_live(s->ent, s->ent_id)) {      /* the game took him, or his body, away */
            s->ent = 0;
            s->handle[0] = s->handle[1] = 0;
        }
        if (s->ent != 0) made++;
        if (s->wait > 0) loading++;
        if (g_rival_dead[i]) dead++;
    }
    g_rival_clear = dead > 0 && loading == 0;
    g_press_held = false;               /* 0.54.0: looked at again below */
    if (made == 0) return;
    if (!x_on(X_RIVAL) || !you_handle(you) || !car_coords(you, at)) return;
    if (!g_rival_guarded) { g_rival_guarded = true; x_begin(X_RIVAL); }
    for (i = 0; i < MAX_RIVAL && x_on(X_RIVAL); i++) {
        Slot *s = g_rival[i];
        if (!slot_alive(s)) continue;
        if (ped_dead(s)) {
            /* 0.58.6: dead while no fight is on, and not by you or yours: nobody fights for it */
            if (!g_rival_dead[i] && !g_rival_spared[i] && !g_rival_hot && !g_scuffle && !rival_blame(s, you, at)) {
                g_rival_spared[i] = true;
                logf_("%s: dead, and not by you or yours: the others leave you alone, he is not counted (0.58.6)", s->who);
            }
            if (g_rival_spared[i]) continue;
            g_rival_dead[i] = true;
            if (!g_rival_hot) { g_rival_hot = true; logf_("rivals: one of them is dead: they fight"); }
            if (!g_rival_done[i] && slow && ped_looted(s)) {        /* 0.32.0: the game's own looting */
                g_rival_done[i] = true;
                logf_("%s: you looted his body", s->who);
            }
            continue;
        }
        alive++;
        if (!g_rival_done[i] && slow && ped_down(s) && ped_looted(s)) {     /* 0.32.0: knocked out and looted */
            g_rival_done[i] = true;
            logf_("%s: you looted him while he was out", s->who);
        }
        /* 0.47.4: knocked out counts as put down (the scripts' dead bits too), and one who ran
         * more than RIVAL_FAR m from you no longer holds the corner. */
        if (ped_out(s)) {
            out++;
            /* 0.58.6: knocked out while no fight is on, and not by you or yours: as with the dead */
            if (!g_rival_dead[i] && !g_rival_spared[i] && !g_rival_hot && !g_scuffle && !rival_blame(s, you, at)) {
                g_rival_spared[i] = true;
                logf_("%s: knocked out, and not by you or yours: the others leave you alone, he is not counted (0.58.6)", s->who);
            }
            if (!g_rival_dead[i] && !g_rival_spared[i]) {
                g_rival_dead[i] = true;
                /* 0.54.0: in a fist fight the first one out is only that; the second brings the guns */
                if (!g_rival_hot && !(g_scuffle && ++g_scuf_out < 2)) g_rival_hot = true;
                logf_("%s: knocked out: counts as down%s", s->who, g_rival_hot ? "" : " (a fist fight still)");
            }
        } else {
            float p[4] = { 0, 0, 0, 0 };
            g_rival_spared[i] = false;      /* 0.58.6: he is on his feet again */
            if (g_rival_hot && car_coords(s->handle, p)
                && (p[0] - at[0]) * (p[0] - at[0]) + (p[1] - at[1]) * (p[1] - at[1]) > RIVAL_FAR * RIVAL_FAR) ran++;
            else up++;
        }
        if ((s->role == 2 || s->role == 3) && !s->buffed && s->handle[0] != 0 && s->age >= 10) boss_buff(s);     /* 0.26.0; 3 0.28.0 */
        if (!g_rival_hot && slow && rival_hurt(s, you, at)) {
            /* 0.54.0: your own bare hands start a fist fight with those near him, not a gun fight
             * (unless one of them has his gun on you already) */
            bool fists = g_hurt_you && x_on(X_RISK) && !you_armed(you);
            int k;
            for (k = 0; k < MAX_RIVAL && fists; k++) if (g_press[k] == 2) fists = false;
            if (!fists) { g_rival_hot = true; logf_("%s: hurt by you or yours: they fight", s->who); }
            else if (!g_scuffle) { g_scuffle = true; g_scuf_out = 0; logf_("%s: hit by you with your hands: those near him come with their fists (0.54.0)", s->who); }
        }
    }
    if (!g_rival_hot && alive > 0 && x_on(X_SHOT)) {                           /* 0.24.0 */
        const char *why = rival_provoked(you, at);
        if (why != NULL) { g_rival_hot = true; logf_("rivals: %s: they fight", why); }
    }
    g_rival_clear = up == 0 && loading == 0;      /* 0.47.4: was alive == 0 */
    for (i = 0, dead = 0; i < MAX_RIVAL; i++) if (g_rival_dead[i]) dead++;
    if (dead == 0) g_rival_clear = false;
    if (g_rival_clear != was_clear)
        logf_("rivals: %s (%d dead or out, %d knocked out now, %d ran off)", g_rival_clear ? "all down: the corner is clear" : "not clear any more", dead, out, ran);
    else if (g_rival_hot && !g_rival_clear && g_tick % 800 == 3)
        logf_("rivals: %d still standing near you, %d knocked out, %d ran off, %d dead or out, %d loading", up, out, ran, dead, loading);
    for (i = 0; i < MAX_RIVAL && x_on(X_RIVAL); i++) {
        Slot *s = g_rival[i];
        if (!slot_alive(s) || ped_dead(s)) continue;
        if (g_rival_hot) {
            if (s->role == 4 && !drive_board(s, you)) continue;     /* 0.28.0 */
            if (!s->body_fight || g_fists[i] || g_press[i] != 0) {     /* 0.54.0: or he was at you with his fists, or stood over you */
                g_fists[i] = false;
                g_press[i] = g_press_want[i] = 0;
                s->body_fight = true;
                ped_native(s, RVA_NAT_BLOCK_EVENTS, 0, 0, NULL);
                if (s->gun == 0) foe_arm(s);
                foe_attack(s, you);
                logf_("%s: comes for you", s->who);
            }
            foe_gun_keep(s, you, false);
        } else if (press_step(s, i, you, at)) {
            /* 0.54.0: he walks up to you, holds you up, or is at you with his fists */
        } else if (s->role == 5) {
            /* 0.52.0 ("the cartel man ... with armed guards"): a guard holds his rifle while he
             * stands, as a customer's guards do (crew_step); calm until they fight. */
            if (!s->guard_armed) {
                if (s->handle[0] != 0) {
                    s->guard_armed = true;
                    x_begin(X_RISK);
                    g_arm_rifle = true;
                    foe_arm(s);
                    g_arm_rifle = false;
                    logf_("%s: a guard, armed while he stands", s->who);
                }
            } else if (s->gun != 0) {
                if (s->gun_looks < 60 && g_x_guard < 60) x_begin(X_RISK);
                if (x_on(X_RISK)) foe_gun_keep(s, you, false);
            }
        } else if (slow && !roam_step(s) && !buddy_step(s) && s->act > 0 && x_on(X_ANIM)) crew_idle(s);
    }
}

/* ---- 0.56.0 (set 193: "gang members are dealing so you can see real deals take place around
 * the map especially in the gang zones") -------------------------------------------------------
 *   "CUST b <n> <x> <y> <z> <heading> <model> <r | k | s | n> <place>"
 *        Buyer n (1 to MAX_BUY) is made there and walks up to somebody: r a gang's man (his
 *        place, 1 to MAX_RIVAL), k one of your men (a corner place), s the seller in buyer place
 *        <place>. With n he walks up to nobody: he is a seller himself, stands there and waits
 *        for his buyer, BUY_WAIT looks at most. d (0.58.0): the dealer a tip led you to ("when
 *        you see him he might be dealing with a customer"); he goes the moment a gun comes out.
 *        The buyer stops in front of him (where the game's hand-over clips meet: 1.23 m ahead,
 *        0.29 m to the right), turns to him, and they hand over with the game's full-body give
 *        and receive clips, both ways: the goods, then the money. Then he walks off; a seller
 *        of a street deal walks off too.
 *   "CUST b 0"   all of them walk off
 * Key code 0xED: down while this works. They take no part in a fight: when the gang's men turn
 * on you, or it is fists, they are let go (the game's own reactions then). Unseen in the game. */
#define VK_BUY_ON  0xED
#define VK_GANG_ASK    0xE7     /* asked every tick: the prompt may show; down: pressed on a man not asked before */
#define VK_GANG_AGAIN  0xE2     /* pressed on a man asked already */
#define VK_GANG_BOSS   0xE1     /* pressed on the leader */
#define BUY_WAIT   120000       /* ms a street seller waits for his buyer */
#define RVA_NAT_HEADING_SET 0x03c13b80ull     /* ENTITY::SET_ENTITY_HEADING(entity, radians) */
/* TASK::TASK_GO_STRAIGHT_TO_COORD_RELATIVE_TO_ENTITY(ped, entity, offset (16 bytes: right, ahead,
 * up, in the entity's axes), pace, time in ms (never -1: that sets him down on the point), flag).
 * He stops half a metre short of the point (lib/drug_pack.luau, measured in the game). */
#define RVA_NAT_GO_REL      0x044c5b20ull
#define DICT_GIVE  0x8402ed7du  /* ...hand@give@default@stand@to_stand@hold_rh_mid@rh */
#define DICT_TAKE  0xec1487e9u  /* ...hand@receive@default@stand@from_stand@hold_rh_mid@rh */
#define CLIP_ENTER 0xaf031548u  /* the step in, to someone in front (0.8 s) */
#define CLIP_BASE  0xbea50ddfu  /* the hand-over itself */
enum { B_FREE = 0, B_COME, B_WALK, B_LOAD, B_ENTER, B_PASS, B_BACK, B_STAND };
static struct { int state, place; char kind; ULONGLONG since, close; } g_bs[MAX_BUY];
static bool g_buy_said;
static int  g_buy_lines;
static ULONGLONG g_buy_asked;

/* A clip with its own blends (anim_play blends 0.4 s in and out). */
static bool buy_clip(const Slot *s, uint32_t dict, uint32_t clip, float in, float out) {
    __declspec(align(16)) uint8_t block[0x90];
    __declspec(align(16)) uint64_t args[8] = { 0 };
    float one = 1.0f;
    int forever = -1;
    uint32_t flags = 0;
    memset(block, 0, sizeof block);
    memcpy(block + 0x08, &dict, 4);     memcpy(block + 0x0c, &clip, 4);
    memcpy(block + 0x14, &one, 4);      memcpy(block + 0x18, &one, 4);
    memcpy(block + 0x20, &in, 4);       memcpy(block + 0x24, &out, 4);
    memcpy(block + 0x28, &forever, 4);  memcpy(block + 0x38, &flags, 4);
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = (uint64_t)block;
    return native_run(RVA_NAT_ANIM_PLAY, args, NULL);
}

/* Whom buyer i walks up to, if he is there and at peace. */
static Slot *buy_target(int i) {
    int p = g_bs[i].place;
    Slot *t = NULL;
    if (g_bs[i].kind == 'r' && p >= 1 && p <= MAX_RIVAL) t = g_rival[p - 1];
    else if (g_bs[i].kind == 'k' && p >= 1 && p <= MAX_CORNER) t = g_corner[p - 1];
    else if (g_bs[i].kind == 's' && p >= 1 && p <= MAX_BUY && p - 1 != i) t = g_buy[p - 1];
    else if (g_bs[i].kind == 'd') {     /* 0.58.0: the dealer a tip led you to, while nobody has a gun on him */
        if (g_dl_state != 0 || g_dl_hot || g_dl_over || g_dl_yield || g_dl_aim > 0 || g_dl_scared || g_dl_dead) return NULL;
        t = &g_dealer;
    }
    if (t == NULL || t->ent == 0 || t->wait > 0 || t->handle[0] == 0 || !ped_live(t->ent, t->ent_id) || ped_dead(t) || t->body_fight) return NULL;
    return t;
}

/* Are the two hand-over clip sets in? Asked of the game twice a second until they are (0.56.1:
 * anim_loaded's own asking stops for good after 400 asks; and they are asked for as soon as a
 * buyer sets off, not when he has arrived). */
static bool buy_dicts(void) {
    static const uint32_t dicts[2] = { DICT_GIVE, DICT_TAKE };
    ULONGLONG now = GetTickCount64();
    bool in = true, ask = now - g_buy_asked > 500;
    int k;
    for (k = 0; k < 2; k++) {
        __declspec(align(16)) uint64_t args[8] = { 0 };
        __declspec(align(16)) uint64_t ret[4] = { 0 };
        args[0] = dicts[k];
        if (!native_run(RVA_NAT_ANIM_LOADED, args, ret)) { x_fault(X_ANIM, "asking for a deal's clips"); return false; }
        if (ret[0] & 0xff) continue;
        in = false;
        if (ask) {
            memset(args, 0, sizeof args);
            args[0] = dicts[k];
            if (!native_run(RVA_NAT_ANIM_REQUEST, args, NULL)) { x_fault(X_ANIM, "asking for a deal's clips"); return false; }
        }
    }
    if (ask) g_buy_asked = now;
    return in;
}

/* He walks off (or, still loading, is not made). why: for the log, the first 24 times. */
static void buy_go(int i, const char *why) {
    Slot *s = g_buy[i];
    if (g_buy_lines < 24) { g_buy_lines++; logf_("%s: goes: %s (step %d, %u ms in it)", s->who, why, g_bs[i].state, (unsigned)(GetTickCount64() - g_bs[i].since)); }
    if (s->ent != 0 && ped_live(s->ent, s->ent_id)) {
        if (s->handle[0] != 0 && !ped_dead(s)) ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
        slot_leave(s, s->handle[0] != 0 && !ped_dead(s));
    } else if (s->wait > 0) slot_leave(s, false);
    s->ent = 0;
    s->handle[0] = s->handle[1] = 0;
    g_bs[i].state = B_FREE;
}

static void buy_cmd(const char *m) {
    char hex[24], kind = 0;
    float x = 0, y = 0, z = 0, heading = 0;
    uint64_t model;
    int n = 0, place = 0, i;
    Slot *s;
    if (sscanf_s(m + 1, "%d %f %f %f %f %16s %c %d", &n, &x, &y, &z, &heading, hex, (unsigned)sizeof hex, &kind, 1, &place) != 8) {
        if (sscanf_s(m + 1, "%d", &n) == 1 && n == 0) for (i = 0; i < MAX_BUY; i++) if (g_bs[i].state != B_FREE) buy_go(i, "the script sends them all off");
        return;
    }
    if (n < 1 || n > MAX_BUY || strlen(hex) != 16 || (kind != 'r' && kind != 'k' && kind != 's' && kind != 'n' && kind != 'd')) return;
    if (!(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    model = _strtoui64(hex, NULL, 16);
    s = g_buy[n - 1];
    if (model == 0 || g_state != 1 || g_cust.blocked || cust_off() || !x_on(X_RIVAL) || !x_on(X_ANIM) || g_rival_hot || g_scuffle) return;
    if (g_bs[n - 1].state != B_FREE || s->ent != 0 || s->wait > 0) return;      /* he is busy */
    g_bs[n - 1].state = B_COME;
    g_bs[n - 1].since = GetTickCount64();
    g_bs[n - 1].close = 0;
    g_bs[n - 1].kind = kind;
    g_bs[n - 1].place = place;
    slot_spawn(s, x, y, z, heading, model);
}

/* He turns to the other (SET_ENTITY_HEADING takes radians, 0 north, anticlockwise). */
static void buy_face(const Slot *s, const float *from, const float *to) {
    handle_native(s->handle, RVA_NAT_HEADING_SET, float_bits((float)atan2(-(double)(to[0] - from[0]), (double)(to[1] - from[1]))), 0, NULL);
}

/* Every fifth tick. Each step is timed by the clock. */
static void buy_step(void) {
    ULONGLONG now;
    int i;
    if (g_state != 1 || g_tick % 5 != 1) return;
    now = GetTickCount64();
    for (i = 0; i < MAX_BUY; i++) {
        __declspec(align(16)) uint64_t args[16] = { 0 };
        __declspec(align(16)) float a[4] = { 0, 0, 0, 0 }, b[4] = { 0, 0, 0, 0 };
        float off[4] = { 0.29f, 1.23f, 0.0f, 0.0f };
        Slot *s = g_buy[i], *t;
        ULONGLONG in;
        if (g_bs[i].state == B_FREE) continue;
        if (s->wait > 0) { g_bs[i].since = now; continue; }         /* his model is loading */
        if (s->ent == 0 || !ped_live(s->ent, s->ent_id)) {          /* never made, or the game took him */
            if (g_buy_lines < 24) { g_buy_lines++; logf_("%s: gone (never made, or the game took him), step %d", s->who, g_bs[i].state); }
            s->ent = 0;
            s->handle[0] = s->handle[1] = 0;
            g_bs[i].state = B_FREE;
            continue;
        }
        if (s->handle[0] == 0) continue;
        if (ped_dead(s)) { buy_go(i, "he is dead"); continue; }
        if (g_rival_hot || g_scuffle) { buy_go(i, "a fight is on"); continue; }
        if (!x_on(X_RIVAL) || !x_on(X_ANIM)) { buy_go(i, "a crash guard is off"); continue; }
        in = now - g_bs[i].since;
        switch (g_bs[i].state) {
        case B_COME:
            if (s->age < 40) break;
            if (g_bs[i].kind == 'n') { g_bs[i].state = B_STAND; g_bs[i].since = now; break; }
            buy_dicts();                        /* the clips: in by the time he is there */
            t = buy_target(i);
            if (t == NULL || t->age < 60) { if (in > 20000) buy_go(i, "his dealer is not there"); break; }     /* (a seller may still be loading) */
            if (!g_walk_guarded) { g_walk_guarded = true; x_begin(X_WALK); }
            args[0] = s->handle[0];
            args[1] = s->handle[1];
            args[2] = t->handle[0];
            args[3] = t->handle[1];
            memcpy(&args[4], off, sizeof off);  /* in front of him, where the clips meet */
            args[6] = float_bits(1.0f);         /* pace: a walk */
            args[7] = (uint64_t)(uint32_t)-1;
            args[8] = float_bits(0.35f);        /* how near that point */
            args[9] = 0;                        /* and no further */
            if (!native_run(RVA_NAT_FOLLOW_OFFSET, args, NULL) || !ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL)) {
                x_fault(X_WALK, "sending a buyer up to a dealer");
                buy_go(i, "the walk command faulted");
                break;
            }
            if (g_buy_lines < 24) { g_buy_lines++; logf_("%s: walks up to %s", s->who, t->who); }
            g_bs[i].state = B_WALK;
            g_bs[i].since = now;
            break;
        case B_WALK:
            buy_dicts();
            t = buy_target(i);
            if (t == NULL) { buy_go(i, "his dealer is gone"); break; }
            if (!car_coords(s->handle, a) || !car_coords(t->handle, b)) break;
            if (in > 75000) {
                if (g_buy_lines < 24) { g_buy_lines++; logf_("%s: still %.1f m from %s", s->who, sqrtf((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1])), t->who); }
                buy_go(i, "he never got there");
                break;
            }
            {
                /* 0.56.1: the follow command stops about 2.3 m off whatever is asked (seen with the
                 * customers, and in the first street deal: he never "got there"). From 3.2 m he is
                 * sent to the spot where the clips meet with the go-to-a-point command, and the
                 * hand-over starts when he is on it, or four seconds later from where he stands. */
                float d2 = (a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]);
                if (fabsf(a[2] - b[2]) > 2.5f || d2 > 3.2f * 3.2f) break;
                if (g_bs[i].close == 0) {
                    float spot[4] = { 0.29f, 0.73f, 0.0f, 0.0f };
                    memset(args, 0, sizeof args);
                    args[0] = s->handle[0];
                    args[1] = s->handle[1];
                    args[2] = t->handle[0];
                    args[3] = t->handle[1];
                    memcpy(&args[4], spot, sizeof spot);
                    args[6] = float_bits(1.2f);
                    args[7] = 6000;
                    args[8] = 0;
                    if (!native_run(RVA_NAT_GO_REL, args, NULL)) { x_fault(X_WALK, "a buyer's last steps to a dealer"); buy_go(i, "the last-steps command faulted"); break; }
                    ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
                    g_bs[i].close = now;
                    if (g_buy_lines < 24) { g_buy_lines++; logf_("%s: %.1f m from %s, the last steps", s->who, sqrtf(d2), t->who); }
                    break;
                }
                if (d2 > 1.5f * 1.5f && now - g_bs[i].close < 4000) break;
                if (g_buy_lines < 24) { g_buy_lines++; logf_("%s: stands %.2f m from %s", s->who, sqrtf(d2), t->who); }
            }
            if (g_x_guard < 60) x_begin(X_ANIM);
            buy_face(s, a, b);
            if (g_bs[i].kind == 's') buy_face(t, b, a);         /* a street seller turns to him too */
            g_bs[i].state = B_LOAD;
            g_bs[i].since = now;
            break;
        case B_LOAD:
            t = buy_target(i);
            if (t == NULL) { buy_go(i, "his dealer is gone"); break; }
            if (in > 15000) { buy_go(i, "the hand-over clips never came in"); break; }
            if (in < 400 || !buy_dicts()) break;
            if (g_x_guard < 60) x_begin(X_ANIM);
            t->busy_until = g_tick + 260;           /* his idle clip waits */
            if (!buy_clip(t, DICT_GIVE, CLIP_ENTER, 0.2f, 0.0f) || !buy_clip(s, DICT_TAKE, CLIP_ENTER, 0.2f, 0.0f)) {
                x_fault(X_ANIM, "playing a deal's hand-over clips");
                buy_go(i, "the clip command faulted");
                break;
            }
            if (!g_buy_said) { g_buy_said = true; logf_("%s: hands over with %s (the other deals follow without a line)", s->who, t->who); }
            g_bs[i].state = B_ENTER;
            g_bs[i].since = now;
            break;
        case B_ENTER:                               /* the step in is 0.8 s: then the goods */
            if (in < 780) break;
            t = buy_target(i);
            if (t == NULL) { buy_go(i, "his dealer is gone"); break; }
            buy_clip(t, DICT_GIVE, CLIP_BASE, 0.1f, 0.3f);
            buy_clip(s, DICT_TAKE, CLIP_BASE, 0.1f, 0.3f);
            g_bs[i].state = B_PASS;
            g_bs[i].since = now;
            break;
        case B_PASS:                                /* 0.9 s into it the hands are back: then the money */
            if (in < 900) break;
            t = buy_target(i);
            if (t == NULL) { buy_go(i, "his dealer is gone"); break; }
            buy_clip(s, DICT_GIVE, CLIP_BASE, 0.25f, 0.4f);
            buy_clip(t, DICT_TAKE, CLIP_BASE, 0.35f, 0.4f);
            g_bs[i].state = B_BACK;
            g_bs[i].since = now;
            break;
        case B_BACK:                                /* 1.5 s: done, he goes */
            if (in < 1500) break;
            if (g_bs[i].kind == 's' && g_bs[i].place >= 1 && g_bs[i].place <= MAX_BUY && g_bs[g_bs[i].place - 1].state == B_STAND)
                g_bs[g_bs[i].place - 1].since = now - (BUY_WAIT - 3000);    /* his seller: three seconds more, then off */
            buy_go(i, "the deal is done");
            break;
        case B_STAND:
            if (in > BUY_WAIT) buy_go(i, "a seller: his time is up");
            break;
        }
    }
}

/* ---- 0.23.0: a dealer to rob ("dealers around the map i can buy information on the trapping
 * app to find the dealer and rob them by either using the vanilla robbing or by killing them
 * and vanilla looting them") ------------------------------------------------------------------
 * The scripts sell the tip, know where he is and what he holds; this makes him and says when
 * what he holds is yours.
 *   "CUST I <x> <y> <z> <heading> <model> <clip 0-3> <brave 0/1>"   he stands there
 *   "CUST F"                                                        he goes
 * Unlike everybody else this mod makes he is left to the game's own reactions (events not
 * blocked), so that the game's robbing works on him. He is robbed when the game calls him
 * intimidated and has handed over (0.32.0: the game marks him looted after its hand-over); a
 * brave one draws on a held gun instead, and anyone you hurt fights. Dead or knocked out, he is
 * done with when the game calls him fully looted (ENTITY::_IS_ENTITY_FULLY_LOOTED).
 * Key codes: 0xB9 down while this works, 0xC1 down once he is robbed or looted, 0xC2 down
 * while he fights you. The scripts hand over what he held. */
#define VK_DEALER_ALIVE 0xB9
#define VK_DEALER_DONE  0xC1
#define VK_DEALER_FIGHT 0xC2
#define RVA_NAT_INTIMIDATED   0x04bd0d20ull   /* PED::_IS_PED_INTIMIDATED(ped) -> bool */
#define RVA_NAT_FULLY_LOOTED  0x03c0de70ull   /* ENTITY::_IS_ENTITY_FULLY_LOOTED(entity) -> bool */

static void dealer_cmd(const char *m) {
    char hex[24], gh[MAX_DLG][24];
    float x = 0, y = 0, z = 0, heading = 0;
    uint64_t model;
    int act = 0, brave = 0, men = 0, got, k;
    Slot *s = &g_dealer;
    if (m[0] == 'F') {
        if (s->ent != 0) slot_leave(s, !ped_dead(s) && g_dl_state != 1);
        else if (s->wait > 0) slot_leave(s, false);
        for (k = 0; k < MAX_DLG; k++) {         /* 0.29.0: his men go, unless they are fighting you */
            Slot *g = g_dlg[k];
            if (g->wait > 0) slot_leave(g, false);
            else if (g->ent != 0 && !(g_dl_hot && slot_alive(g) && !ped_dead(g))) slot_leave(g, !ped_dead(g));
        }
        g_dl_over = true;
        g_dl_state = g_dl_aim = g_dl_body = 0;
        g_dl_set_up = g_dl_dead = false;
        g_dl_held = 0;
        g_dl_up = g_dl_gave = false;
        return;
    }
    memset(gh, 0, sizeof gh);
    got = sscanf_s(m + 1, "%f %f %f %f %16s %d %d %d %16s %16s", &x, &y, &z, &heading, hex, (unsigned)sizeof hex, &act, &brave,
                   &men, gh[0], (unsigned)sizeof gh[0], gh[1], (unsigned)sizeof gh[1]);
    if (got < 7 || strlen(hex) != 16) return;
    if (!(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0 || g_cust.blocked || cust_off() || !x_on(X_DEALER)) return;
    if (s->ent != 0 || s->wait > 0 || g_dl_dead || g_dl_state != 0) return;    /* he is there, or was dealt with */
    s->act = act >= 1 && act <= 3 ? act : 0;
    g_dl_brave = brave != 0;
    g_dl_set_up = false;
    g_dl_aim = g_dl_body = 0;
    g_dl_scared = false;
    g_dl_yield = g_dl_up = g_dl_gave = g_dl_own_fight = false;
    g_dl_held = 0;
    slot_spawn(s, x, y, z, heading, model);
    /* 0.29.0: his men, a step behind him on either side, facing as he does */
    g_dl_hot = g_dl_over = false;
    for (k = 0; k < MAX_DLG; k++) {
        float r = heading * 3.14159265f / 180.0f, side = k == 0 ? -1.6f : 1.6f, back = -1.3f;
        uint64_t gm = got >= 10 + k && strlen(gh[k]) == 16 ? _strtoui64(gh[k], NULL, 16) : 0;
        g_dlg_set[k] = g_dlg_on[k] = g_dlg_dead[k] = false;
        if (k >= men || gm == 0 || g_dlg[k]->ent != 0 || g_dlg[k]->wait > 0) continue;
        g_dlg[k]->act = 0;
        /* the game's heading turns left from north: ahead is (-sin, cos), across is (cos, sin) */
        slot_spawn(g_dlg[k], x + side * cosf(r) - back * sinf(r), y + side * sinf(r) + back * cosf(r), z, heading, gm);
    }
}

/* 0.29.0: whom you are locked on to with no gun in your hand: talking to him. */
static bool you_talk_to(const uint64_t *you, uint64_t *who) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) uint64_t out[4] = { 0, 0, 0, 0 };
    __declspec(align(16)) uint64_t w[2] = { 0, 0 };
    if (!x_on(X_FOE)) return false;
    args[1] = (uint64_t)(uintptr_t)out;
    args[3] = 1;
    if (!native_run(RVA_NAT_LOCK_TARGET, args, ret) || !(ret[0] & 0xff) || out[0] == 0) return false;
    memset(args, 0, sizeof args);
    args[0] = you[0];
    args[1] = you[1];
    args[2] = (uint64_t)(uintptr_t)w;
    if (native_run(RVA_NAT_HELD_WEAPON, args, ret) && is_gun((uint32_t)w[0])) return false;
    who[0] = out[0];
    who[1] = out[1];
    return true;
}
static bool is_slot(const Slot *s, const uint64_t *who) {
    return s->handle[0] != 0 && s->handle[0] == who[0] && s->handle[1] == who[1];
}

static void dealer_fight(Slot *s, const uint64_t *you, const char *why) {
    g_dl_state = 1;
    ped_native(s, RVA_NAT_BLOCK_EVENTS, 0, 0, NULL);
    if (s->gun == 0) foe_arm(s);
    foe_attack(s, you);
    logf_("dealer: %s: he fights", why);
}

static void dealer_hot(const uint64_t *you, const char *why, bool him) {
    if (!g_dl_hot) logf_("dealer: %s: his men open fire", why);
    g_dl_hot = true;
    if (him && g_dl_state == 0 && slot_alive(&g_dealer) && !ped_dead(&g_dealer)) dealer_fight(&g_dealer, you, why);
}

/* 0.58.0: hands up, facing you. TASK::TASK_HANDS_UP(ped, ms, facing ped, ms to face, flags): the
 * argument places were read in the game's own code (ped at +0, an int at +0x10, a handle at
 * +0x18, ints at +0x28 and +0x30). Unseen in the game. */
#define RVA_NAT_HANDS_UP 0x044c6a30ull
static bool hands_up(const Slot *s, const uint64_t *you, int ms) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    args[0] = s->handle[0];
    args[1] = s->handle[1];
    args[2] = (uint64_t)(uint32_t)ms;
    args[3] = you[0];
    args[4] = you[1];
    args[5] = (uint64_t)(uint32_t)-1;
    args[6] = 0;
    if (!native_run(RVA_NAT_HANDS_UP, args, NULL)) { x_fault(X_DEALER, "putting a man's hands up"); return false; }
    return true;
}

/* 0.58.0: the dealer gives it up, and so do his men: guns away, hands up, and they stay so
 * (their events stay blocked) until the scripts are done with him. Hurt one and they fight. */
static void guards_yield(const uint64_t *you, const char *why) {
    int k;
    if (g_dl_yield) return;
    g_dl_yield = true;
    logf_("dealer: %s: he is not a brave one, his men stand down", why);
    for (k = 0; k < MAX_DLG; k++) {
        __declspec(align(16)) uint64_t args[8] = { 0 };
        Slot *g = g_dlg[k];
        if (!slot_alive(g) || ped_dead(g)) continue;
        if (g->gun != 0) {
            args[0] = g->handle[0];
            args[1] = g->handle[1];
            args[2] = HASH_UNARMED;
            args[3] = 1;
            args[7] = 4;
            if (!native_run(RVA_NAT_CURRENT_WEAPON, args, NULL)) x_fault(X_RISK, "a dealer's man putting his gun away");
            g->gun_seen = false;
            g->gun_looks = 0;
        }
        ped_native(g, RVA_NAT_BLOCK_EVENTS, 1, 0, NULL);
        if (x_on(X_DEALER) && hands_up(g, you, 180000)) logf_("%s: gun away, hands up", g->who);
    }
}

/* 0.29.0: his men. Armed from the start; they fight once anything sets them off. */
static void guard_step(const uint64_t *you, const float *at, bool slow) {
    __declspec(align(16)) uint64_t who[2] = { 0, 0 };
    bool talk = false;
    int k;
    if (slow) talk = you_talk_to(you, who);
    /* 0.58.0: only a brave one's crew turns on you for talking to them */
    if (talk && g_dl_brave && !g_dl_hot && !g_dl_over && g_dl_state == 0 && is_slot(&g_dealer, who)) dealer_hot(you, "you tried to talk to him", true);
    for (k = 0; k < MAX_DLG; k++) {
        Slot *s = g_dlg[k];
        float d2;
        if (s->ent != 0 && s->wait == 0 && !ped_live(s->ent, s->ent_id)) { s->ent = 0; s->handle[0] = s->handle[1] = 0; }
        if (!slot_alive(s)) continue;
        d2 = (s->pos[0] - at[0]) * (s->pos[0] - at[0]) + (s->pos[1] - at[1]) * (s->pos[1] - at[1]);
        if (ped_dead(s)) {
            if (!g_dlg_dead[k]) { g_dlg_dead[k] = true; logf_("%s: dead", s->who); }
            if (g_dl_over && d2 > 150.0f * 150.0f) slot_leave(s, false);
            continue;
        }
        if (g_dl_over && (!g_dl_hot || d2 > 150.0f * 150.0f)) { slot_leave(s, !g_dl_hot); continue; }
        if (!g_dlg_set[k]) {
            g_dlg_set[k] = true;
            ped_native(s, RVA_NAT_BLOCK_EVENTS, 1, 0, NULL);    /* he stands his ground */
            if (!foe_arm(s)) logf_("%s: no gun for him", s->who);
            else logf_("%s: armed, with the dealer", s->who);
        }
        if (g_dl_hot) {
            if (!g_dlg_on[k]) { g_dlg_on[k] = true; if (s->gun == 0) foe_arm(s); foe_attack(s, you); }
            foe_gun_keep(s, you, false);
            continue;
        }
        if (!g_dl_yield) foe_gun_keep(s, you, false);       /* the gun stays in his hand (0.58.0: not once they have stood down) */
        if (!slow) continue;
        if (rival_hurt(s, you, at)) dealer_hot(you, "one of his men was hurt by you or yours", true);
        else if (g_dl_yield) continue;
        else if (talk && is_slot(s, who)) { if (g_dl_brave) dealer_hot(you, "you tried to talk to one of his men", true); }
        else if (d2 < 15.0f * 15.0f && you_aim_at(s)) {
            if (g_dl_brave) dealer_hot(you, "a gun on one of his men", true);
            else guards_yield(you, "a gun on one of his men");
        }
    }
}

static void dealer_step(void) {
    __declspec(align(16)) uint64_t you[2] = { 0, 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    __declspec(align(16)) float at[4] = { 0, 0, 0, 0 };
    __declspec(align(16)) float his[4] = { 0, 0, 0, 0 };
    Slot *s = &g_dealer;
    float d2;
    bool slow, close, scared, aimed;
    if (g_state != 1 || g_tick % 5 != 4) return;
    slow = g_tick % 40 == 4;
    if (s->ent != 0 && s->wait == 0 && !ped_live(s->ent, s->ent_id)) {      /* the game took him, or his body, away */
        s->ent = 0;
        s->handle[0] = s->handle[1] = 0;
    }
    if (!x_on(X_DEALER) || !you_handle(you) || !car_coords(you, at)) return;
    if ((slot_alive(s) || slot_alive(g_dlg[0]) || slot_alive(g_dlg[1])) && !g_dl_guarded) { g_dl_guarded = true; x_begin(X_DEALER); }
    if (slot_alive(g_dlg[0]) || slot_alive(g_dlg[1])) guard_step(you, at, slow);
    if (!slot_alive(s) || g_dl_state == 2) return;
    if (!g_dl_set_up) {
        g_dl_set_up = true;
        ped_native(s, RVA_NAT_BLOCK_EVENTS, 0, 0, NULL);        /* the game's own reactions: its robbing needs them */
        logf_("dealer: left to the game's own reactions%s", g_dl_brave ? " (a brave one)" : "");
    }
    his[0] = s->pos[0]; his[1] = s->pos[1]; his[2] = s->pos[2];
    car_coords(s->handle, his);
    d2 = (his[0] - at[0]) * (his[0] - at[0]) + (his[1] - at[1]) * (his[1] - at[1]);
    close = fabsf(his[2] - at[2]) < 3.0f;
    if (ped_dead(s)) {
        bool looted;
        g_dl_dead = true;
        if (!slow) return;
        if (!ped_native(s, RVA_NAT_FULLY_LOOTED, 0, 0, ret)) { x_fault(X_DEALER, "asking whether a body was looted"); return; }
        looted = (ret[0] & 0xff) != 0;
        if (looted) {                           /* 0.32.0: the game's looting only */
            g_dl_state = 2;
            logf_("dealer: the game says his body is looted: what he held is yours");
        }
        return;
    }
    if (slow && ped_down(s) && ped_looted(s)) {     /* 0.32.0: knocked out and looted */
        g_dl_state = 2;
        logf_("dealer: you looted him while he was out: what he held is yours");
        slot_leave(s, false);
        return;
    }
    if (g_dl_state == 1) { foe_gun_keep(s, you, false); return; }
    if (!slow) return;
    if (rival_hurt(s, you, at)) { dealer_hot(you, "he was hurt by you or yours", true); return; }
    if (g_dl_brave && !slot_alive(g_dlg[0]) && !slot_alive(g_dlg[1])) {     /* 0.29.0: alone he is no friendlier (0.58.0: a brave one) */
        __declspec(align(16)) uint64_t who[2] = { 0, 0 };
        if (you_talk_to(you, who) && is_slot(s, who)) { dealer_hot(you, "you tried to talk to him", true); return; }
    }
    if (!x_on(X_RIVAL) || !x_on(X_DEALER)) return;
    if (!ped_native(s, RVA_NAT_INTIMIDATED, 0, 0, ret)) { x_fault(X_DEALER, "asking whether a ped is intimidated"); return; }
    scared = (ret[0] & 0xff) != 0;
    aimed = d2 < 12.0f * 12.0f && close && you_aim_at(s);
    g_dl_aim = scared || aimed ? g_dl_aim + 1 : 0;
    if (g_dl_aim >= 1 && !g_dl_hot && (slot_alive(g_dlg[0]) || slot_alive(g_dlg[1]))) {
        if (g_dl_brave) dealer_hot(you, "a gun on him", false);
        else guards_yield(you, "a gun on him");         /* 0.58.0 */
    }
    if (g_dl_brave && !scared && g_dl_aim >= 2) { dealer_fight(s, you, "a gun on him and he is a brave one"); return; }
    if (!g_dl_brave && g_dl_aim >= 1 && !g_dl_gave) {
        /* 0.58.0: he is to give it up. The game's own robbery does that when it calls him
         * intimidated (seen with the first dealers; unseen with a gang's man). When it does not:
         * if the game has him fighting you, that is said and he is a fighter; else after 6 looks
         * (about 8 s) with the gun on him the plugin puts his hands up, and after 10 he hands it
         * over with the hand-over clip the deals use. */
        if (!scared && fights_you(s->handle, you)) {
            if (!g_dl_own_fight) { g_dl_own_fight = true; logf_("dealer: he was to give it up, but the game's own reactions have him fighting you"); }
            g_dl_state = 1;
            return;
        }
        g_dl_held = scared ? 0 : g_dl_held + 1;
        if (g_dl_held == 1) logf_("dealer: a gun on him, he is not a brave one: waiting for the game to call him intimidated");
        if (g_dl_held >= 4) buy_dicts();
        if (g_dl_held == 6 && !g_dl_up) {
            g_dl_up = true;
            logf_("dealer: the game has not called him intimidated after 6 looks: hands up by the plugin");
            hands_up(s, you, 20000);
        }
        if (g_dl_held >= 10 && buy_dicts() && x_on(X_ANIM)) {
            g_dl_gave = true;
            g_dl_held = 0;
            ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
            if (!buy_clip(s, DICT_GIVE, CLIP_BASE, 0.25f, 0.4f)) x_fault(X_ANIM, "a dealer's own hand-over clip");
            logf_("dealer: still not intimidated by the game: he hands it over with the plugin's clip");
            return;
        }
    } else if (g_dl_aim == 0 && !g_dl_gave) g_dl_held = 0;
    if (g_dl_gave) {                    /* a look later (about 1.3 s): the hands have met */
        g_dl_state = 2;
        logf_("dealer: he handed it over (the plugin's clip): what he held is yours");
        slot_leave(s, true);
        return;
    }
    /* 0.32.0 ("it actually waits for the person to do the vanilla handing over animation"):
     * robbed once the game's own robbery has run its course: he is intimidated, hands over (the
     * game's animation) and the game marks him looted. A held gun alone no longer does it. */
    if (scared && !g_dl_scared) { g_dl_scared = true; logf_("dealer: the game says he is intimidated: waiting for his hand-over"); }
    if (!ped_looted(s)) return;
    g_dl_state = 2;
    logf_("dealer: he handed it over (the game marks him looted): what he held is yours");
    slot_leave(s, false);      /* the game has him in hand: let go as he is */
}

/* 0.21.0, "CUST R": the man of your crew you locked on to last is swapped out for good. */
static void crew_swap(void) {
    int k = g_hire_slot;
    Slot *s;
    uint64_t model, was;
    float x, y, z, heading;
    if (k < 0 || k >= MAX_CORNER || !slot_alive(g_corner[k])) { logf_("crew: nobody to swap out (lock on to him and press Triangle first)"); return; }
    s = g_corner[k];
    looks_read();
    was = g_look[k].model != 0 ? g_look[k].model : s->model;
    pool_add(was);
    if (g_bans < MAX_BANS && !look_banned(was, g_look[k].outfit)) {
        g_ban[g_bans].model = was;
        g_ban[g_bans].outfit = g_look[k].outfit;
        g_bans++;
    }
    model = look_other(was, k);
    if (model == 0) {                           /* everybody on the list is gone: all but him may come again */
        g_bans = 0;
        g_ban[g_bans].model = was;
        g_ban[g_bans].outfit = g_look[k].outfit;
        g_bans++;
        model = look_other(was, k);
        logf_("crew: everybody on the list was swapped out; all but this one may come again");
        if (model == 0) model = was;
    }
    logf_("%s: swapped out for good (model %016llx, outfit %08x; %d gone, %d on the list); model %016llx takes his place", s->who,
          (unsigned long long)was, g_look[k].outfit, g_bans, g_pool_n, (unsigned long long)model);
    g_look[k].model = model;
    g_look[k].outfit = 0;
    looks_save();
    x = s->pos[0]; y = s->pos[1]; z = s->pos[2]; heading = s->heading;
    slot_leave(s, true);
    g_hire_slot = -1;
    slot_spawn(s, x, y, z, heading, model);
}

/* "S x y z heading model" puts the ped there (or keeps the one already there), "D" removes
 * him; for the customer "W" lets him walk off and "V car seat" sends him to a car. */
static void handle_ped_in(Slot *s, const char *m) {
    char op = 0, hex[24];
    float x = 0, y = 0, z = 0, heading = 0;
    uint64_t model;
    if (m[0] == 'D') {
        slot_delete(s);
        if (!s->customer) car_delete();
        else { g_risk_mode = RISK_NONE; risk_job_over(); }
        return;
    }
    if (m[0] == 'W') {
        /* In the middle of a hand-over he stays until it is over. A robber at work stays too. */
        if (s->customer && !risk_job_over()) { if (g_hold > 0) g_walk_due = true; else cust_walk(); }
        return;
    }
    if (m[0] == 'C') { if (!s->customer) car_want(m + 1); return; }
    if (m[0] == 'Q' || m[0] == 'E' || m[0] == 'X') { if (s == &g_cust) wait_cmd(m); return; }
    if (m[0] == 'K' || m[0] == 'L' || m[0] == 'M') { if (s == &g_cust) corner_cmd(m); return; }
    if (m[0] == 'G' || m[0] == 'J' || m[0] == 'U') { if (s == &g_cust) body_cmd(m); return; }
    if (m[0] == 'R') { if (s == &g_cust && !g_cust.blocked && !cust_off()) crew_swap(); return; }
    if (m[0] == 'Y' || m[0] == 'Z' || m[0] == 'B') { if (s == &g_cust) rival_cmd(m); return; }
    if (m[0] == 'p') { if (s == &g_cust) press_cmd(m); return; }                       /* 0.54.0 */
    if (m[0] == 'b') { if (s == &g_cust) buy_cmd(m); return; }                         /* 0.56.0 */
    if (m[0] == 'l') {                                                                 /* 0.56.0: the leader's place */
        int place = 0;
        if (s == &g_cust && sscanf_s(m + 1, "%d", &place) == 1 && place >= 0 && place <= MAX_RIVAL) g_gang_boss = place;
        return;
    }
    if (m[0] == 'A') { if (s == &g_cust && !g_cust.blocked && !cust_off()) drive_cmd(m); return; }    /* 0.28.0 */
    if (m[0] == 'I' || m[0] == 'F') { if (s == &g_cust) dealer_cmd(m); return; }
    if (m[0] == 'N') {                          /* 0.21.1: "CUST N <model> <model> ...": the scripts' whole list */
        const char *p = m + 1;
        char *end = NULL;
        if (s != &g_cust) return;
        while (*p != 0) {
            uint64_t v = _strtoui64(p, &end, 16);
            if (end == p) break;
            pool_add(v);
            p = end;
        }
        return;
    }
    if (m[0] == 'H') { ped_handover(s, m + 1); return; }
    if (m[0] == 'u') {
        /* 0.53.0 ("the handover doesnt work": the scripts' walk order never moved him): "CUST u
         * <stop_at> [pace]" (small u: U is the bodyguards'): the customer walks up to you and stops <stop_at> m off, with the same
         * command as the walk to your car door (cust_ride), from here. stop_at 0: he stands again. */
        __declspec(align(16)) uint64_t args[16] = { 0 };
        __declspec(align(16)) uint64_t you[2] = { 0, 0 };
        float stop_at = 0.75f, pace = 1.0f;
        if (s != &g_cust || s->ent == 0 || s->handle[0] == 0 || s->riding || !ped_live(s->ent, s->ent_id)) return;
        if (sscanf_s(m + 1, " %f %f", &stop_at, &pace) < 1) return;
        if (stop_at <= 0.0f) {
            ped_native(s, RVA_NAT_CLEAR_TASKS, 0, 0, NULL);
            ped_native(s, RVA_NAT_STAND_STILL, (uint64_t)(uint32_t)-1, 0, NULL);
            ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL);
            logf_("customer: stands where he is again");
            return;
        }
        if (stop_at > 5.0f) stop_at = 5.0f;
        if (pace < 0.5f || pace > 3.0f) pace = 1.0f;
        if (!you_handle(you)) return;
        args[0] = s->handle[0];
        args[1] = s->handle[1];
        args[2] = you[0];
        args[3] = you[1];
        {
            /* 0.53.1 (0.53.0 in the game: told twice, he stood 2.3 m off): not your middle but a
             * spot stop_at m in front of you (your own axes: x right, y ahead), to within 0.2 m */
            __declspec(align(16)) float off[4] = { 0.0f, 0.0f, 0.0f, 0.0f };
            off[1] = stop_at;
            memcpy(&args[4], off, sizeof off);
        }
        args[6] = float_bits(pace);
        args[7] = (uint64_t)(uint32_t)-1;   /* for as long as it takes */
        args[8] = float_bits(0.2f);
        args[9] = 0;
        if (!native_run(RVA_NAT_FOLLOW_OFFSET, args, NULL) || !ped_native(s, RVA_NAT_KEEP_TASK, 1, 0, NULL))
            pedlog(s, true, "the walk-up command faulted");
        else logf_("customer: walks up to you (stops %.2f m off, pace %.1f)", stop_at, pace);
        return;
    }
    if (m[0] == 'G') {                          /* 0.51.0: "CUST G <dictionary> <clip>": he plays it once */
        unsigned d = 0, c = 0;
        if (s != &g_cust || sscanf_s(m + 1, " %x %x", &d, &c) != 2 || d == 0 || c == 0) return;
        g_cust_clip[0] = d;
        g_cust_clip[1] = c;
        g_cust_clip_wait = 130;
        return;
    }
    if (m[0] == 'T') { if (!s->customer) deal_text(m + 1); return; }
    if (m[0] == 'P') { if (s->customer) sale_settings(m + 1); return; }
    if (m[0] == 'O') { if (s->customer) sale_options(m + 1); return; }
    if (m[0] == 'V') {
        __declspec(align(16)) uint64_t car[2] = { 0, 0 };
        uint8_t bytes[16];
        int seat = -1;
        /* 0.17.6 ("the rival gang also it says they are coming to the car"): a stick-up, a trap or a
         * guarded deal: he stays at the spot (the scripts no longer ask; this is in case they do). */
        if (!s->customer || m[1] != ' ' || g_risk_mode != RISK_NONE || g_crew_state != 0) return;
        for (int i = 0; i < 16; i++) {
            int hi = hexval(m[2 + i * 2]), lo = hi < 0 ? -1 : hexval(m[3 + i * 2]);
            if (lo < 0) return;
            bytes[i] = (uint8_t)(hi * 16 + lo);
        }
        memcpy(car, bytes, 16);
        {
            int warp = 0;
            if (m[34] != ' ' || sscanf_s(m + 35, "%d %d", &seat, &warp) < 1) return;
            cust_ride(car, seat, warp != 0);
        }
        return;
    }
    if (sscanf_s(m, "%c %f %f %f %f %16s", &op, 1, &x, &y, &z, &heading, hex, (unsigned)sizeof hex) != 6) return;
    if (op != 'S' || strlen(hex) != 16) return;
    if (!(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 5000.0f)) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0) return;
    if (s->customer) {
        /* 0.12.0: what is this order? A trap has gangsters in the customer's place; after a
         * stick-up nobody else comes. */
        bool fresh = !g_risk_rolled;
        int mode;
        wait_promote(x, y);
        mode = risk_roll(x, y, z);
        if (fresh) crew_begin(mode);
        if (mode == RISK_GANG) {
            /* 0.17.3 ("a few customers didnt spawn": he walked off as the order began, the
             * gangsters stood in his place with their guns away): the customer stays as the
             * bait, the gang beside him; he walks off when they hold you up. */
            (void)fresh;
            if (g_risk_state != R_WAIT) return;
            gang_spawn(x, y, z, heading);
        }
        if (g_crew_state == 1) {
            crew_spawn(x, y, z, heading);
            if (!g_crew_car_asked) { g_crew_car_asked = true; crew_car(x, y, z, heading); }
        }
        if (mode == RISK_ROB && g_risk_state != R_WAIT) return;
    }
    slot_spawn(s, x, y, z, heading, model);
}
/* 0.42.0: the Cook's lines are the Plug's, with his own van and his own words on the prompt. */
static void handle_ped(Slot *s, const char *m) {
    Car *was = g_c;
    g_for_cook = s == &g_cookman;
    if (g_for_cook) g_c = &g_car_cook;
    handle_ped_in(s, m);
    g_c = was;
    g_for_cook = false;
}

/* ---- Following bin\vise.log ---- */
static int hexval(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

/* ---- Drawing on a screen surface (0.14.0) ----
 * VISE leaves the game's picture-drawing commands out of what a script may call, so a script
 * asks here, with lines in bin\vise.log:
 *     drug_menu: GFX B <surface id> <id to go back to> <order, -1 = leave it> <order to go back to> <1 = only while the phone is out>
 *     drug_menu: GFX P <0|1> <key, 16 hex> <key, 16 hex> <u1> <v1> <u2> <v2>
 *     drug_menu: GFX R <x><y><w><h> (3 hex each, 4095ths of the surface)<rrggbbaa> ...   (20 hex a box)
 *     drug_menu: GFX T <x><y> (3 hex each)<dot width><dot height> (4 hex each, 65535ths)<rrggbbaa> <text>
 *     drug_menu: GFX E      the list is whole: draw it every frame from now on
 *     drug_menu: GFX X      stop
 *     drug_menu: GFX K      still here (a list is dropped after 20 s without a GFX line)
 * B starts a new list, P names the picture the boxes after it are cut from (0: a pack of the
 * picture store and a picture's name hash; 1: the two keys of the other sprite command), and
 * every box is that picture, stretched and tinted. The game takes 400 sprites a frame, from
 * all scripts together; what does not fit is left out. Letters are boxes too (the font of
 * drug_menu.luau, 5 x 8 dots, 6 dots from one letter to the next). */
#define GFX_MARKER              "drug_menu: GFX "
#define RVA_NAT_TEXT_RENDER_ID  0x044c3f40ull   /* HUD::SET_TEXT_RENDER_ID(id) */
#define RVA_NAT_GFX_ORDER       0x03c15f20ull   /* GRAPHICS::SET_SCRIPT_GFX_DRAW_ORDER(order) */
#define RVA_NAT_SPRITE_SCRIPT   0x03c07b10ull   /* GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV(pack, hash, x, y, w, h, turn, r, g, b, a, u1, v1, u2, v2) */
#define RVA_NAT_SPRITE_UV       0x03c07d40ull   /* GRAPHICS::_DRAW_SPRITE_WITH_UV(key, key, the same thirteen) */
#define RVA_NAT_PHONE_TASK      0x04bd18b0ull   /* PED::IS_PED_RUNNING_MOBILE_PHONE_TASK(ped, bool) -> bool */
#define GFX_MAX 400
#define GFX_TEX 16
typedef struct { float x, y, w, h; uint32_t rgba; uint8_t tex; } GfxItem;
typedef struct { uint64_t a, b; float uv[4]; int way; } GfxTex;
typedef struct { GfxItem item[GFX_MAX]; GfxTex tex[GFX_TEX]; int n, ntex, rt, back, order, order_back, need_phone, cut; } GfxList;
static GfxList   g_gfx[2];
static int       g_gfx_live = -1, g_gfx_draft;
static bool      g_gfx_dead, g_gfx_font_ok;
static ULONGLONG g_gfx_seen;
static uint16_t  g_gfx_glyph[95];
static const char GFX_FONT[] =
    "!2Pb0!1@3@!1`3`@4P4!2`93X3I2@0T0!09[9<0C0J0Q0X0!1188P8a1;0B0I0R0T0[0d0!11:0A0!A@30:0Z0c0!C@10:0Z0a0!"
    ":PI2@0D0P0T0!:PH4!Q1Z0a0!H4!Y9!<0C0J0Q0X0!8P<P12a2C0J0Q0!2`a290!`412<880K0R0Y0!04a2T8;0B0K0X0!3`P4:0A0H0!"
    "04@3L@a280X0!@HI2a221T890!04Q@<0C0J0!12I2a288<8P8T8!<H12I288a1[0!99Q9!99Q1Z0a0!30:0A0H0Q0Z0c0!@4P4!10:0C0L0S0Z0a0!"
    "12<880K0R0b0!<PJH12P8a280I0!8X<X12Q2!0`12I2a2<8T8!8P12a2<0\\0!0`D@11a1;0[0!0`13a3I2!0`13I2!8PLH12a2J1<0!"
    "0`4`I2!2`12a2!3Xa122X0!0`40;0B0I0R0[0d0!0`a3!0`4`B890;0!0`4`A0J0S0!8P<P12a2!0`12I2<8!8P<H12a1R0[0d0!"
    "0`12I2<8R0[0d0!13`3I288T8!2`04!0X4Xa2!0P4PY0[0b0!0X4XJ@a0c0!0848X8\\8A0C0J0Q0S0!0@4@R@I0K0!04`4<0C0J0Q0X0!"
    "1`21b1!80A0J0S0\\0!3`11a1!2090;0@0D0!`4!10:0C0!LHA2Q2a2X0!0`L@a2B1I0!A2H@a2\\0!4`H@a2A1K0!P4A2a2H@L0!"
    "9X21H2<0!a:DPA2H@!0`LHB1I0!BPa220A0!CPi130B0!0`C0J0Q0Z0c0!2`a210!@PLHJ8A0C0!@PLHB1I0!A2H@L@a2!@XA2L@a2!"
    "DXA2H@a2!@PB1I0L0!`3A2Q2H0\\0!1Xb1@2\\0!DP@Ha1[0!@@D@Y0[0b0!@HDHR8a0c0!@0D0I0K0R0Y0[0`0d0!@8D8Q0S0Z0a0h0!"
    "@4`4K0R0Y0!:8R830I0c0!2`!:8R810K0a0!A0H0J0L0S0!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
    "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
    "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!";

static void gfx_font(void) {
    int p = 0, g;
    for (g = 0; g < 95; g++) {
        g_gfx_glyph[g] = (uint16_t)p;
        while (GFX_FONT[p] && GFX_FONT[p] != '!') p += 2;
        if (GFX_FONT[p]) p++;
    }
    g_gfx_font_ok = true;
}

static void gfx_add(GfxList *l, float x, float y, float w, float h, uint32_t rgba) {
    GfxItem *it;
    if (l->ntex == 0) return;
    if (l->n >= GFX_MAX) { l->cut++; return; }
    it = &l->item[l->n++];
    it->x = x + w * 0.5f;
    it->y = y + h * 0.5f;
    it->w = w;
    it->h = h;
    it->rgba = rgba;
    it->tex = (uint8_t)(l->ntex - 1);
}

/* n hex digits; false at the first character that is not one (the line's end too). */
static bool gfx_hex(const char *s, int n, uint64_t *out) {
    uint64_t v = 0;
    int i, d;
    for (i = 0; i < n; i++) {
        d = hexval(s[i]);
        if (d < 0) return false;
        v = v * 16 + (uint64_t)d;
    }
    *out = v;
    return true;
}

static void gfx_line(const char *m) {
    GfxList *l = &g_gfx[g_gfx_draft];
    uint64_t v[5];
    const char *p = m + 1;
    char op = m[0];

    if (g_gfx_dead) return;
    g_gfx_seen = GetTickCount64();
    while (*p == ' ') p++;
    if (op == 'X') {
        if (g_gfx_live >= 0) logf_("gfx: off");
        g_gfx_live = -1;
    } else if (op == 'B') {
        int rt = 0, back = 0, order = -1, order_back = -1, need = 1;
        if (sscanf_s(p, "%d %d %d %d %d", &rt, &back, &order, &order_back, &need) < 2) return;
        memset(l, 0, sizeof *l);
        l->rt = rt;
        l->back = back;
        l->order = order;
        l->order_back = order_back;
        l->need_phone = need;
    } else if (op == 'P') {
        int way = 0;
        char ka[20] = "", kb[20] = "";
        float u1 = 0, v1 = 0, u2 = 1, v2 = 1;
        GfxTex *t = &l->tex[l->ntex];
        if (l->ntex >= GFX_TEX) return;
        if (sscanf_s(p, "%d %16s %16s %f %f %f %f", &way, ka, (unsigned)sizeof ka, kb, (unsigned)sizeof kb, &u1, &v1, &u2, &v2) < 3) return;
        if (strlen(ka) != 16 || strlen(kb) != 16 || !gfx_hex(ka, 16, &t->a) || !gfx_hex(kb, 16, &t->b)) return;
        t->way = way != 0;
        t->uv[0] = u1;
        t->uv[1] = v1;
        t->uv[2] = u2;
        t->uv[3] = v2;
        l->ntex++;
    } else if (op == 'R') {
        for (; gfx_hex(p, 3, &v[0]) && gfx_hex(p + 3, 3, &v[1]) && gfx_hex(p + 6, 3, &v[2]) && gfx_hex(p + 9, 3, &v[3])
               && gfx_hex(p + 12, 8, &v[4]); p += 20)
            gfx_add(l, v[0] / 4095.0f, v[1] / 4095.0f, v[2] / 4095.0f, v[3] / 4095.0f, (uint32_t)v[4]);
    } else if (op == 'T') {
        float x, y, pw, ph;
        const char *s;
        if (!g_gfx_font_ok) gfx_font();
        if (!gfx_hex(p, 3, &v[0]) || !gfx_hex(p + 3, 3, &v[1]) || !gfx_hex(p + 6, 4, &v[2]) || !gfx_hex(p + 10, 4, &v[3])
            || !gfx_hex(p + 14, 8, &v[4]) || p[22] != ' ') return;
        x = v[0] / 4095.0f;
        y = v[1] / 4095.0f;
        pw = v[2] / 65535.0f;
        ph = v[3] / 65535.0f;
        for (s = p + 23; *s && *s != '\r'; s++, x += 6 * pw) {
            int c = (unsigned char)*s, q;
            if (c < 32 || c > 126) continue;
            for (q = g_gfx_glyph[c - 32]; GFX_FONT[q] && GFX_FONT[q] != '!'; q += 2) {
                int u = GFX_FONT[q] - 48, w = GFX_FONT[q + 1] - 48;
                gfx_add(l, x + (u % 8) * pw, y + (u / 8) * ph, (w % 8 + 1) * pw, (w / 8 + 1) * ph, (uint32_t)v[4]);
            }
        }
    } else if (op == 'E') {
        g_gfx_live = g_gfx_draft;
        g_gfx_draft ^= 1;
        logf_("gfx: %d sprites on surface %d (%d left out)", l->n, l->rt, l->cut);
    }
}

/* 0.57.0 ("is there anyway to make the app faster and smoother"): the same commands by event.
 * A line in vise.log costs the script one of its 16 lines a tick, so a page took several ticks
 * to arrive. VISE hands a script's events on to plugins (vise.events.emit -> the host's event
 * bus, up to 32 KB): drug_menu.luau now sends a whole list in one "drug_gfx" event, its lines
 * (what follows "GFX " in the log form) parted by line feeds. The payload is JSON: a quoted
 * string with its escapes. Key code 0x5E is "down" once an event has arrived here (the script
 * sends "K" every two seconds), so the script only sends this way when it works. */
#define VK_GFX_EVENT 0x5E
static bool g_gfx_events, g_gfx_ev_ok;      /* subscribed; and an event has in fact arrived (the script sends "K" now and then) */
static char g_gfx_ev[33000];
static void gfx_event(void *user, const Str *name, const Str *payload) {
    const char *p, *end;
    char *line;
    size_t n = 0;

    (void)user; (void)name;
    if (!g_gfx_ev_ok) { g_gfx_ev_ok = true; logf_("gfx: the first event arrived: the app may send its drawing this way"); }
    if (!payload || !payload->ptr || payload->len == 0 || payload->len >= sizeof g_gfx_ev) return;
    p = payload->ptr;
    end = p + payload->len;
    if (*p == '"') {
        p++;
        if (end > p && end[-1] == '"') end--;
        while (p < end && n < sizeof g_gfx_ev - 1) {
            char c = *p++;
            if (c == '\\' && p < end) {
                c = *p++;
                if (c == 'n') c = '\n';
                else if (c == 'r') continue;
                else if (c == 't' || c == 'b' || c == 'f') c = ' ';
                else if (c == 'u') {
                    uint64_t v = '?';
                    if (end - p >= 4 && gfx_hex(p, 4, &v)) p += 4;
                    c = v >= 32 && v < 127 ? (char)v : v == 10 ? '\n' : '?';
                }
            }
            g_gfx_ev[n++] = c;
        }
    } else {
        memcpy(g_gfx_ev, p, payload->len);
        n = payload->len;
    }
    g_gfx_ev[n] = 0;
    for (line = g_gfx_ev; *line; ) {
        char *nl = strchr(line, '\n');
        if (nl) *nl = 0;
        if (*line) gfx_line(line);
        if (!nl) break;
        line = nl + 1;
    }
}

static bool gfx_one(uint64_t rva, uint64_t a) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    args[0] = a;
    return native_run(rva, args, NULL);
}

/* Every frame: the list, onto its surface. */
static void gfx_step(void) {
    __declspec(align(16)) uint64_t args[16];
    __declspec(align(16)) uint64_t you[2] = { 0, 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    GfxList *l;
    bool ok;
    int i;

    if (g_gfx_live < 0 || g_gfx_dead || g_state != 1) return;
    if (GetTickCount64() - g_gfx_seen > 20000) {
        g_gfx_live = -1;
        logf_("gfx: no word from the script for 20 s: off");
        return;
    }
    l = &g_gfx[g_gfx_live];
    if (l->n == 0) return;
    if (l->need_phone && (!you_handle(you) || !handle_native(you, RVA_NAT_PHONE_TASK, 0, 0, ret) || (ret[0] & 0xFF) == 0)) return;
    ok = gfx_one(RVA_NAT_TEXT_RENDER_ID, (uint32_t)l->rt);
    if (ok && l->order >= 0) ok = gfx_one(RVA_NAT_GFX_ORDER, (uint32_t)l->order);
    for (i = 0; ok && i < l->n; i++) {
        const GfxItem *it = &l->item[i];
        const GfxTex *t = &l->tex[it->tex];
        memset(args, 0, sizeof args);
        args[0] = t->a;
        args[1] = t->way ? t->b : (uint64_t)(uint32_t)t->b;
        args[2] = float_bits(it->x);
        args[3] = float_bits(it->y);
        args[4] = float_bits(it->w);
        args[5] = float_bits(it->h);
        args[6] = float_bits(0.0f);
        args[7] = it->rgba >> 24;
        args[8] = (it->rgba >> 16) & 0xFF;
        args[9] = (it->rgba >> 8) & 0xFF;
        args[10] = it->rgba & 0xFF;
        args[11] = float_bits(t->uv[0]);
        args[12] = float_bits(t->uv[1]);
        args[13] = float_bits(t->uv[2]);
        args[14] = float_bits(t->uv[3]);
        ok = native_run(t->way ? RVA_NAT_SPRITE_UV : RVA_NAT_SPRITE_SCRIPT, args, NULL);
    }
    if (l->order >= 0) gfx_one(RVA_NAT_GFX_ORDER, (uint32_t)l->order_back);
    gfx_one(RVA_NAT_TEXT_RENDER_ID, (uint32_t)l->back);
    if (!ok) {
        g_gfx_dead = true;
        g_gfx_live = -1;
        logf_("gfx: a draw command faulted: drawing is off until the game restarts");
    }
}

static void handle_line(const char *line, size_t len) {
    const char *m = NULL;
    __declspec(align(16)) uint64_t handle[2];
    char op = 0, hex[40];
    unsigned hash = 0;
    int qty = 0, attempt = 0, carried = 0, carried2 = -1, got;
    uint8_t bytes[16];
    uint64_t ped = 0;
    size_t i;

    m = strstr(line, GFX_MARKER);
    if (m) { gfx_line(m + sizeof(GFX_MARKER) - 1); return; }
    /* (The markers are all the same length; a whole one must fit before the line's end.) */
    for (i = 0; i + PLUG_MARKER_LEN <= len; i++) {
        if (memcmp(line + i, PLUG_MARKER, PLUG_MARKER_LEN) == 0) { handle_ped(&g_plug, line + i + PLUG_MARKER_LEN); return; }
        if (memcmp(line + i, COOK_MARKER, PLUG_MARKER_LEN) == 0) { handle_ped(&g_cookman, line + i + PLUG_MARKER_LEN); return; }
        if (memcmp(line + i, CUST_MARKER, CUST_MARKER_LEN) == 0) { handle_ped(&g_cust, line + i + CUST_MARKER_LEN); return; }
        if (memcmp(line + i, MARK_MARKER, MARK_MARKER_LEN) == 0) { handle_mark(line + i + MARK_MARKER_LEN); return; }
        if (memcmp(line + i, NAVI_MARKER, NAVI_MARKER_LEN) == 0) { handle_navi(line + i + NAVI_MARKER_LEN); return; }
        if (memcmp(line + i, UNBL_MARKER, UNBL_MARKER_LEN) == 0) { handle_unbl(line + i + UNBL_MARKER_LEN); return; }
        if (memcmp(line + i, ICON_MARKER, ICON_MARKER_LEN) == 0) { handle_icon(line + i + ICON_MARKER_LEN); return; }
        if (memcmp(line + i, WORK_MARKER, WORK_MARKER_LEN) == 0) { handle_work(line + i + WORK_MARKER_LEN); return; }
        if (memcmp(line + i, PROP_MARKER, PROP_MARKER_LEN) == 0) { handle_prop(line + i + PROP_MARKER_LEN); return; }
        if (memcmp(line + i, WEAR_MARKER, WEAR_MARKER_LEN) == 0) { handle_wear(line + i + WEAR_MARKER_LEN); return; }      /* 0.50.0 */
        if (memcmp(line + i, RISK_MARKER, RISK_MARKER_LEN) == 0) { risk_settings(line + i + RISK_MARKER_LEN - 1); return; }
        if (memcmp(line + i, CREW_MARKER, CREW_MARKER_LEN) == 0) { crew_settings(line + i + CREW_MARKER_LEN - 1); return; }
    }
    for (i = 0; i + MARKER_LEN < len; i++) {
        if (memcmp(line + i, MARKER, MARKER_LEN) == 0) { m = line + i + MARKER_LEN; break; }
    }
    if (!m) return;
    got = sscanf_s(m, "%c %8x %d %32s %d %d %d", &op, 1, &hash, &qty, hex, (unsigned)sizeof hex, &attempt, &carried, &carried2);
    if (got < 5) return;
    /* 0.28.2: for B, P and Q a sixth number is the cash the game counts as carried.
     * 0.58.10: a seventh is the game's other count (see g_game_cash2). */
    if ((op == 'B' || op == 'P' || op == 'Q') && got >= 6 && carried >= 0) {
        g_game_cash = carried;
        g_game_cash2 = got == 7 && carried2 >= 0 ? carried2 : -1;
    }
    /* For B the last number is the price; everywhere else it is the attempt. */
    if ((op != 'R' && op != 'A' && op != 'B' && op != 'Q' && op != 'D' && op != 'P' && op != 'K' && op != 'Y') || hash == 0 || qty < 1 || attempt < 0 || strlen(hex) != 32) return;
    if (carried < 0 || carried > 100000) carried = 0;
    if ((op == 'P' || op == 'K' || op == 'Y') && hash != HASH_CASH) return;
    if (qty > (hash == HASH_CASH && (op == 'A' || op == 'P' || op == 'K' || op == 'Y') ? 100000000 : 1000)) return;
    if (op == 'K') g_bank_state = 0;
    if (op == 'Y') g_bpay_state = 0;
    if (attempt > (op == 'B' ? 100000000 : 8)) return;
    for (i = 0; i < 16; i++) {
        int hi = hexval(hex[i * 2]), lo = hexval(hex[i * 2 + 1]);
        if (hi < 0 || lo < 0) return;
        bytes[i] = (uint8_t)(hi * 16 + lo);
    }
    memcpy(handle, bytes, 16);
    if (handle[0] == 0) return;
    if (!call_entity(handle, &ped)) { disable("handle-to-entity faulted"); return; }
    if (ped <= 0x10000) { logf_("request ignored: that ped no longer exists"); return; }
    if (op == 'A' && hash == HASH_CASH && risk_busy()) { logf_("no sale: there is trouble at the drop-off"); return; }
    if (op == 'R') do_remove(ped, hash, qty, attempt, carried);
    else if (op == 'D') do_dump(ped);
    else if (op == 'A') do_add(ped, hash, qty, attempt);
    else if (op == 'B') do_buy(ped, hash, qty, attempt);
    else if (op == 'P') do_pay(ped, qty);
    else if (op == 'K') do_bank(ped, qty, got >= 6 && carried == 1);
    else if (op == 'Y') do_bpay(ped, qty);
    else do_query(ped);
}

static bool open_log(void) {
    LARGE_INTEGER size;
    g_log = CreateFileW(g_log_path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                        NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (g_log == INVALID_HANDLE_VALUE) return false;
    /* Start at the end: requests from before now are over. */
    g_log_pos = GetFileSizeEx(g_log, &size) ? size.QuadPart : 0;
    g_line_len = 0;
    return true;
}

static void poll_log(void) {
    char buf[4096];
    LARGE_INTEGER size, pos;
    DWORD got = 0, i;
    int rounds = 0;

    if (g_log == INVALID_HANDLE_VALUE) {
        if (g_tick % 120 == 0) open_log();
        return;
    }
    if (!GetFileSizeEx(g_log, &size)) return;
    if (size.QuadPart < g_log_pos) { g_log_pos = size.QuadPart; g_line_len = 0; } /* log restarted */
    while (size.QuadPart > g_log_pos && rounds++ < 8 && g_state == 1) {
        pos.QuadPart = g_log_pos;
        if (!SetFilePointerEx(g_log, pos, NULL, FILE_BEGIN)) return;
        if (!ReadFile(g_log, buf, sizeof buf, &got, NULL) || got == 0) return;
        g_log_pos += got;
        for (i = 0; i < got && g_state == 1; i++) {
            char c = buf[i];
            if (c == '\n') {
                g_line[g_line_len] = 0;
                handle_line(g_line, g_line_len);
                g_line_len = 0;
            } else if (g_line_len < sizeof g_line - 1) {
                g_line[g_line_len++] = c;
            }
        }
    }
}

/* <larp>\bin\plugins\drug-inv.asi  ->  <larp>\bin\vise.log */
static bool find_log_path(void) {
    wchar_t *slash;
    int up;
    DWORD len = GetModuleFileNameW(g_self, g_log_path, MAX_PATH * 2);
    if (len == 0 || len >= MAX_PATH * 2) return false;
    for (up = 0; up < 2; up++) {
        slash = wcsrchr(g_log_path, L'\\');
        if (!slash) return false;
        *slash = 0;
    }
    return wcscat_s(g_log_path, MAX_PATH * 2, L"\\vise.log") == 0;
}

/* ---- The controller, for the scripts ---- */
#define RVA_LUAU_KEYSTATE  0x13EF00ull   /* vise-luau.asi as it was up to 8 Dec 2026: where it keeps GetAsyncKeyState */
#define RVA_LUAU_KEYSTATE2 0x156F58ull   /* the same in VISE 0.3.2's */
#define VK_PAD_FIRST  0xC3               /* VK_GAMEPAD_A */
#define VK_PAD_LAST   0xD2               /* VK_GAMEPAD_RIGHT_THUMBSTICK_BUTTON */
#define VK_PAD_IS_PS  0xD9               /* no key of Windows': "down" while the pad last used is a PlayStation one */
#define VK_PAD_BLOCK  0xDA               /* nor this: asking for it holds the game's own controls for a moment */
#define VK_PAD_BLOCK_DRIVE  0xDB         /* the same, but what drives a vehicle stays on (0.15.2: the menu, open in one) */
#define VK_PAD_STAY_IN  0xDC             /* only getting out of the vehicle is held (0.15.2: the phone is out in one, and
                                          * the button that opens the app is the one that gets you out) */
#define RVA_NAT_DISABLE_CONTROL  0x04bc94f0ull   /* PAD::DISABLE_CONTROL_ACTION(0, control's hash, true): for one frame */

static ULONGLONG  g_block_until;     /* the menu asked for the game's controls to be held until then; 0 = no */
static bool       g_block_drive;     /* and asked for the driving controls to be left on */
/* 0.46.0 ("you should be able to walk whilst placing items"): key 0xBA asked for holds the game's
 * controls but walking (the left stick) and looking; key 0x9D says this plugin can. */
#define VK_PAD_BLOCK_WALK  0xBA
#define VK_PAD_WALK_ALIVE  0x9D
static bool       g_block_walk;
static const uint32_t INPUT_WALK[] = { 0x4d8fb4c1u, 0xfda83190u, 0x8fd015d8u, 0xd27782e3u, 0x7065027du, 0xb4e465b4u };
static ULONGLONG  g_stay_until;      /* the menu asked for getting out of the vehicle to be held until then; 0 = no */
static int        g_block_state;     /* 0 = never held yet, 1 = it has been, -1 = faulted: left alone */

/* Selling by locking on (see further down): two more codes that are no keys of Windows'. */
#define VK_SALE        0x97          /* asked while a hand-over is possible; "down" once, when it was done */
#define VK_SALE_ALIVE  0x98          /* "down" while this plugin can tell a lock-on: the scripts then use it */
#define VK_PAD_Y       0xC6          /* Y, Triangle on a DualSense */
#define VK_CUST_OFF    0x99          /* "down" while no customer will be made: the drop-off script says so */
#define VK_DEAL        0x96          /* asked while you stand with the Plug; "down" once, when you locked on to him and pressed */
#define VK_DEAL_ALIVE  0x95          /* "down" while the Plug has a body this plugin can tell a lock-on to */
#define VK_COOK        0x0E          /* 0.42.0: the same two for the Cook (drug_cook.luau asks while you stand with him) */
#define VK_COOK_ALIVE  0x0F
#define VK_COOK_KNOWN  0x0A          /* "down" while this plugin is one that makes the Cook and moves props (0.42.0 on) */

/* Will no customer be made (switched off after the game closed while one was being made, or
 * given up on for this session)? */
static bool cust_off(void) {
    return g_cust.blocked                       /* 0.50.2: the crash guard's file no longer switches them off */
        || g_cust.failures >= slot_max_failures(&g_cust) || g_cust.vanished >= slot_max_vanished(&g_cust);
}
static ULONGLONG  g_sale_until;      /* the drop-off script asked until then; 0 = no */
static int        g_sale_state;      /* 0 = fine, -1 = faulted: off for the session */
static ULONGLONG  g_sale_fired;      /* locked on and pressed, at this time: kept for the script to read, half a second */
static ULONGLONG  g_deal_until, g_deal_fired;   /* the same two for the Plug (drug_plug.luau asks) */
static ULONGLONG  g_cook_fired;                 /* 0.42.0: the press on the Cook */
static Slot      *g_deal_slot = &g_plug;        /* who was asked about last: the Plug or the Cook (you stand with one of them) */

typedef struct { WORD buttons; BYTE lt, rt; SHORT lx, ly, rx, ry; } PadButtons;
typedef struct { DWORD packet; PadButtons pad; } PadState;
typedef DWORD (WINAPI *FnPadGet)(DWORD index, PadState *out);
typedef SHORT (WINAPI *FnKeyState)(int vk);

static FnPadGet   g_pad_get;
static FnKeyState g_key_real;
static int        g_pad_hook;        /* 0 = not yet, 1 = in place, -1 = given up */
/* 0.28.1 ("the mod should run by controller and still work whilst being clicked off the screen"):
 * vise-luau.asi's is_key_down answers "up" for every key unless the window in front is the
 * game's (GetForegroundWindow, then GetWindowThreadProcessId against its own process). Its two
 * slots sit beside the key routine's; this plugin takes the second one's place and says "the
 * game" always, noting whether it really was. The controller then counts with the game in the
 * background; keyboard keys still count only with it in front. */
typedef DWORD (WINAPI *FnWindowPid)(HWND w, LPDWORD pid);
static FnWindowPid   g_pid_real;
typedef HWND (WINAPI *FnForeground)(void);
static FnForeground  g_fg_real;
static volatile LONG g_unfocused;     /* the last is_key_down asked with another window in front */
static uint64_t   g_pad_rva;         /* where vise-luau.asi keeps its key routine, once found */
static int        g_pad_misses;      /* looks at vise-luau.asi that did not find its key routine */
static uint32_t   g_pad_tick;
static uint32_t   g_pad_bits;        /* bit n = key code VK_PAD_FIRST + n is down */
static ULONGLONG  g_pad_read_at, g_pad_retry[4];

/* XInput's button bits, in the order of Windows' gamepad key codes from VK_GAMEPAD_A on:
 * A B X Y, RB LB, (LT RT: analogue, below), d-pad up down left right, Menu, View, sticks. */
static const WORD PAD_ORDER[16] = { 0x1000, 0x2000, 0x4000, 0x8000, 0x0200, 0x0100, 0, 0,
                                    0x0001, 0x0002, 0x0004, 0x0008, 0x0010, 0x0020, 0x0040, 0x0080 };

/* ---- The DualSense (PlayStation 5 pad), which XInput does not show ----
 * Its input reports are read straight from the HID device, on a thread of their own. Nothing is
 * ever written to the pad, and Windows gives every open handle its own queue of reports, so the
 * game (which reads the pad through SDL) loses nothing.
 *
 * The three reports a DualSense sends (after the report number in byte 0):
 *   USB, report 0x01, 64 bytes:       sticks 1-4, L2 5, R2 6, counter 7, buttons 8 9 10
 *   Bluetooth, report 0x31, 78 bytes: one byte more in front: sticks 2-5, ..., buttons 9 10 11
 *   Bluetooth, report 0x01 (the short one, until a program asks the pad for the full one):
 *                                     sticks 1-4, buttons 5 6 7, L2 8, R2 9
 * First button byte: low four bits the d-pad (0 up, then clockwise in eighths, 8 = let go),
 * then square 0x10, cross 0x20, circle 0x40, triangle 0x80. Second: L1 0x01, R1 0x02, L2 0x04,
 * R2 0x08, Create 0x10, Options 0x20, L3 0x40, R3 0x80. */
#define DS_VENDOR  0x054C
#define DS_PAD     0x0CE6
#define DS_EDGE    0x0DF2   /* DualSense Edge: the same reports */

static volatile LONG g_ds_bits;      /* as g_pad_bits, from the DualSense */
static volatile LONG g_ds_link;      /* 0 = none, 1 = USB, 2 = Bluetooth */
static volatile LONG g_ds_started;
static LONG          g_ds_said = -1;
static int           g_pad_kind;     /* which pad was used last: 0 = Xbox style, 1 = PlayStation */

/* A report's buttons as the bits of g_pad_bits, or -1 when it is not a report of the pad's state. */
static int32_t ds_parse(const uint8_t *r, uint32_t len, bool bluetooth) {
    static const uint8_t HAT[8] = { 1, 1 | 8, 8, 2 | 8, 2, 2 | 4, 4, 1 | 4 };   /* up 1, down 2, left 4, right 8 */
    uint8_t b0, b1, hat;
    int32_t bits = 0;
    if (len >= 12 && r[0] == 0x31 && bluetooth) { b0 = r[9]; b1 = r[10]; }
    else if (len >= 10 && r[0] == 0x01 && bluetooth) { b0 = r[5]; b1 = r[6]; }
    else if (len >= 11 && r[0] == 0x01 && !bluetooth) { b0 = r[8]; b1 = r[9]; }
    else return -1;
    hat = b0 & 0x0F;
    if (b0 & 0x20) bits |= 1 << 0;                 /* cross    = A */
    if (b0 & 0x40) bits |= 1 << 1;                 /* circle   = B */
    if (b0 & 0x10) bits |= 1 << 2;                 /* square   = X */
    if (b0 & 0x80) bits |= 1 << 3;                 /* triangle = Y */
    if (b1 & 0x02) bits |= 1 << 4;                 /* R1 = RB */
    if (b1 & 0x01) bits |= 1 << 5;                 /* L1 = LB */
    if (b1 & 0x04) bits |= 1 << 6;                 /* L2 = LT */
    if (b1 & 0x08) bits |= 1 << 7;                 /* R2 = RT */
    if (hat < 8) bits |= (int32_t)HAT[hat] << 8;   /* d-pad: bits 8 to 11 */
    if (b1 & 0x20) bits |= 1 << 12;                /* Options = Menu */
    if (b1 & 0x10) bits |= 1 << 13;                /* Create  = View */
    if (b1 & 0x40) bits |= 1 << 14;                /* L3 */
    if (b1 & 0x80) bits |= 1 << 15;                /* R3 */
    return bits;
}

/* Is this HID device path a DualSense? USB paths say "vid_054c&pid_0ce6", Bluetooth ones
 * "vid&0002054c_pid&0ce6". */
static bool ds_path(const wchar_t *path) {
    wchar_t low[400];
    size_t i;
    for (i = 0; path[i] && i < 399; i++) low[i] = (wchar_t)towlower(path[i]);
    low[i] = 0;
    if (!wcsstr(low, L"054c")) return false;
    return wcsstr(low, L"pid_0ce6") || wcsstr(low, L"pid&0ce6") || wcsstr(low, L"pid_0df2") || wcsstr(low, L"pid&0df2");
}

/* Opens the first DualSense there is. `bluetooth` and `size` (of a report) are filled in. */
static HANDLE ds_open(bool *bluetooth, uint32_t *size) {
    GUID hid;
    HDEVINFO set;
    SP_DEVICE_INTERFACE_DATA face;
    HANDLE found = INVALID_HANDLE_VALUE;
    HidD_GetHidGuid(&hid);
    set = SetupDiGetClassDevsW(&hid, NULL, NULL, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
    if (set == INVALID_HANDLE_VALUE) return found;
    face.cbSize = sizeof face;
    for (DWORD i = 0; found == INVALID_HANDLE_VALUE && SetupDiEnumDeviceInterfaces(set, NULL, &hid, i, &face); i++) {
        union { SP_DEVICE_INTERFACE_DETAIL_DATA_W d; wchar_t room[420]; } detail;
        HIDD_ATTRIBUTES attr;
        PHIDP_PREPARSED_DATA parsed = NULL;
        HIDP_CAPS caps;
        HANDLE h;
        detail.d.cbSize = sizeof(SP_DEVICE_INTERFACE_DETAIL_DATA_W);
        if (!SetupDiGetDeviceInterfaceDetailW(set, &face, &detail.d, sizeof detail, NULL, NULL)) continue;
        if (!ds_path(detail.d.DevicePath)) continue;
        h = CreateFileW(detail.d.DevicePath, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL,
                        OPEN_EXISTING, FILE_FLAG_OVERLAPPED, NULL);
        if (h == INVALID_HANDLE_VALUE) continue;
        attr.Size = sizeof attr;
        memset(&caps, 0, sizeof caps);
        if (HidD_GetAttributes(h, &attr) && attr.VendorID == DS_VENDOR
            && (attr.ProductID == DS_PAD || attr.ProductID == DS_EDGE)
            && HidD_GetPreparsedData(h, &parsed)) {
            if (HidP_GetCaps(parsed, &caps) == HIDP_STATUS_SUCCESS
                && caps.InputReportByteLength >= 10 && caps.InputReportByteLength <= 512) {
                *size = caps.InputReportByteLength;
                *bluetooth = caps.InputReportByteLength > 64;
                found = h;
            }
            HidD_FreePreparsedData(parsed);
        }
        if (found == INVALID_HANDLE_VALUE) CloseHandle(h);
    }
    SetupDiDestroyDeviceInfoList(set);
    return found;
}

static DWORD WINAPI ds_thread(LPVOID unused) {
    HANDLE event = CreateEventW(NULL, TRUE, FALSE, NULL);
    (void)unused;
    if (!event) return 0;
    for (;;) {
        bool bluetooth = false;
        uint32_t size = 0;
        HANDLE h = ds_open(&bluetooth, &size);
        if (h == INVALID_HANDLE_VALUE) { Sleep(2000); continue; }
        InterlockedExchange(&g_ds_link, bluetooth ? 2 : 1);
        int quiet = 0;
        for (;;) {
            uint8_t report[512];
            OVERLAPPED over;
            DWORD got = 0;
            int32_t bits;
            memset(&over, 0, sizeof over);
            over.hEvent = event;
            ResetEvent(event);
            if (!ReadFile(h, report, size, &got, &over)) {
                if (GetLastError() != ERROR_IO_PENDING) break;                  /* unplugged */
                if (WaitForSingleObject(event, 500) != WAIT_OBJECT_0) {         /* the pad has gone quiet */
                    CancelIo(h);
                    GetOverlappedResult(h, &over, &got, TRUE);
                    /* 0.46.0: a pad that sends nothing has not changed (over Bluetooth it may only
                     * send on a change); its buttons are let go only after 2 s of that. */
                    if (++quiet >= 4) InterlockedExchange(&g_ds_bits, 0);
                    continue;
                }
                if (!GetOverlappedResult(h, &over, &got, FALSE)) break;
            }
            quiet = 0;
            bits = ds_parse(report, got, bluetooth);
            if (bits >= 0) InterlockedExchange(&g_ds_bits, bits);
        }
        CloseHandle(h);
        InterlockedExchange(&g_ds_bits, 0);
        InterlockedExchange(&g_ds_link, 0);
        Sleep(1000);
    }
}

static void pad_read(void) {
    ULONGLONG now = GetTickCount64();
    WORD buttons = 0;
    BYTE lt = 0, rt = 0;
    uint32_t bits = 0, ds;
    DWORD i;
    if (!g_pad_get || now - g_pad_read_at < 8) return;
    g_pad_read_at = now;
    for (i = 0; i < 4; i++) {
        PadState s;
        if (now < g_pad_retry[i]) continue;
        memset(&s, 0, sizeof s);
        if (g_pad_get(i, &s) != 0) { g_pad_retry[i] = now + 2000; continue; }   /* no pad there: asking is slow */
        buttons |= s.pad.buttons;
        if (s.pad.lt > lt) lt = s.pad.lt;
        if (s.pad.rt > rt) rt = s.pad.rt;
    }
    for (i = 0; i < 16; i++) if (PAD_ORDER[i] && (buttons & PAD_ORDER[i])) bits |= 1u << i;
    if (lt > 100) bits |= 1u << 6;
    if (rt > 100) bits |= 1u << 7;
    /* A DualSense that some program also shows as an Xbox pad counts as the PlayStation pad it is. */
    ds = (uint32_t)g_ds_bits;
    if (ds) g_pad_kind = 1;
    else if (bits) g_pad_kind = 0;
    g_pad_bits = bits | ds;
}

/* Takes GetAsyncKeyState's place in vise-luau.asi. */
static SHORT WINAPI pad_keystate(int vk) {
    if (vk >= VK_PAD_FIRST && vk <= VK_PAD_LAST) {
        pad_read();
        return (g_pad_bits >> (vk - VK_PAD_FIRST)) & 1 ? (SHORT)0x8000 : 0;
    }
    if (vk == VK_PAD_IS_PS) {
        pad_read();
        return g_pad_kind == 1 ? (SHORT)0x8000 : 0;
    }
    if (vk == VK_PAD_BLOCK || vk == VK_PAD_BLOCK_DRIVE || vk == VK_PAD_BLOCK_WALK) {
        g_block_until = GetTickCount64() + 250;
        g_block_drive = vk == VK_PAD_BLOCK_DRIVE;
        g_block_walk = vk == VK_PAD_BLOCK_WALK;
        return 0;
    }
    if (vk == VK_PAD_WALK_ALIVE) return g_state == 1 ? (SHORT)0x8000 : 0;     /* 0.46.0 */
    if (vk == VK_WORK_ALIVE) {           /* 0.47.0 */
        if (g_state != 1) return 0;
        g_work_until = GetTickCount64() + 250;
        return (SHORT)0x8000;
    }
    if (vk >= VK_WORK_HIT && vk < VK_WORK_HIT + MAX_WORK) {
        ULONGLONG now = GetTickCount64(), fired = g_work_fired[vk - VK_WORK_HIT];
        g_work_fired[vk - VK_WORK_HIT] = 0;
        return g_state == 1 && fired != 0 && now - fired < 500 ? (SHORT)0x8000 : 0;
    }
    if (vk == VK_PAD_STAY_IN) {
        g_stay_until = GetTickCount64() + 250;
        return 0;
    }
    /* No customer to lock on to, no sale by locking on: the scripts then use the old buttons. */
    if (vk == VK_SALE_ALIVE) return g_state == 1 && g_sale_state == 0 && !cust_off() ? (SHORT)0x8000 : 0;
    if (vk == VK_CUST_OFF) return g_state == 1 && cust_off() ? (SHORT)0x8000 : 0;
    if (vk == VK_RISK_NEW || vk == VK_PAY_ALIVE) return g_state == 1 ? (SHORT)0x8000 : 0;
    if (vk == VK_RISK_ORDER) return g_state == 1 && g_risk_mode != RISK_NONE ? (SHORT)0x8000 : 0;
    if (vk == VK_WAIT_ALIVE) return g_state == 1 && !cust_off() ? (SHORT)0x8000 : 0;
    if ((vk >= VK_RISK_OVER && vk <= VK_RISK_ROBBED) || (vk >= VK_RISK_DOWN && vk <= VK_GANG_FIGHT) || vk == VK_RISK_GONE)
        return g_state == 1 && g_risk_key == vk ? (SHORT)0x8000 : 0;
    if (vk == 0x59 && risk_busy()) return 0;     /* Y hands over at the drop-off: not in the middle of trouble */
    if (vk == VK_SALE) {
        ULONGLONG now = GetTickCount64(), fired = g_sale_fired;
        if (risk_busy()) return 0;
        g_sale_until = now + 250;
        g_sale_fired = 0;
        return fired != 0 && now - fired < 500 ? (SHORT)0x8000 : 0;
    }
    if (vk == VK_DEALER_ALIVE) return g_state == 1 && x_on(X_DEALER) && x_on(X_RIVAL) && !g_cust.blocked && !cust_off() ? (SHORT)0x8000 : 0;
    if (vk == VK_DEALER_DONE) return g_state == 1 && g_dl_state == 2 ? (SHORT)0x8000 : 0;
    if (vk == VK_BANK_OK) return g_bank_state == 1 ? (SHORT)0x8000 : 0;     /* 0.30.0 */
    if (vk == VK_BANK_NO) return g_bank_state == 2 ? (SHORT)0x8000 : 0;
    if (vk == VK_BPAY_ALIVE) return g_state == 1 ? (SHORT)0x8000 : 0;      /* 0.45.0 */
    if (vk == VK_BPAY_OK) return g_bpay_state == 1 ? (SHORT)0x8000 : 0;
    if (vk == VK_BPAY_NO) return g_bpay_state == 2 ? (SHORT)0x8000 : 0;
    if (vk == VK_DEALER_FIGHT) return g_state == 1 && (g_dl_state == 1 || (g_dl_hot && !g_dl_over)) ? (SHORT)0x8000 : 0;
    if (vk == VK_RIVAL_ALIVE) return g_state == 1 && x_on(X_RIVAL) && !g_cust.blocked && !cust_off() ? (SHORT)0x8000 : 0;
    if (vk == VK_RIVAL_HOT) return g_state == 1 && g_rival_hot ? (SHORT)0x8000 : 0;
    if (vk == VK_PRESS_ON) return g_state == 1 && x_on(X_RIVAL) && x_on(X_RISK) ? (SHORT)0x8000 : 0;        /* 0.54.0 */
    if (vk == VK_PRESS_HELD) return g_state == 1 && g_press_held && !g_rival_hot && !g_scuffle ? (SHORT)0x8000 : 0;
    if (vk == VK_SCUFFLE) return g_state == 1 && g_scuffle && !g_rival_hot ? (SHORT)0x8000 : 0;
    if (vk == VK_RIVAL_CLEAR) return g_state == 1 && g_rival_clear ? (SHORT)0x8000 : 0;
    /* 0.25.0: up to twelve men, so these say how many: the bodies you have stood at (bits 1, 2,
     * 4, 8 on 0xD6, 0xD7, 0xD8, 0xB8) and how many are dead (on 0x3A, 0x3B, 0x3C, 0x3D). */
    if (vk == VK_BUY_ON) return g_state == 1 && x_on(X_RIVAL) && x_on(X_ANIM) && !g_cust.blocked && !cust_off() ? (SHORT)0x8000 : 0;     /* 0.56.0 */
    if (vk == VK_GFX_EVENT) return g_gfx_events && g_gfx_ev_ok && !g_gfx_dead ? (SHORT)0x8000 : 0;        /* 0.57.0 */
    if (vk == VK_CREW_BIG) return g_state == 1 && x_on(X_RIVAL) ? (SHORT)0x8000 : 0;       /* 0.55.0: 44 places, jobs 6, acts 4-6, "CUST Z 1" */
    if (vk == 0xD6 || vk == 0xD7 || vk == 0xD8 || vk == 0xB8 || vk == 0x3E || (vk >= 0x3A && vk <= 0x3D) || vk == 0x3F || vk == 0xEA || vk == 0xEB) {
        bool dead_count = (vk >= 0x3A && vk <= 0x3D) || vk == 0x3F || vk == 0xEA;     /* 0.26.0: fifth bits 0x3E, 0x3F; 0.55.0: sixth bits 0xEB, 0xEA */
        int i, count = 0, bit = vk == 0xEA || vk == 0xEB ? 5 : vk == 0xB8 ? 3 : vk == 0x3E || vk == 0x3F ? 4 : dead_count ? vk - 0x3A : vk - 0xD6;
        if (g_state != 1) return 0;
        for (i = 0; i < MAX_RIVAL; i++) if (dead_count ? g_rival_dead[i] : g_rival_done[i]) count++;
        return (count >> bit) & 1 ? (SHORT)0x8000 : 0;
    }
    if (vk == VK_SWAP_ALIVE) return g_state == 1 && x_on(X_BODY) && !cust_off() ? (SHORT)0x8000 : 0;
    if (vk == VK_HIRE_ALIVE) return g_state == 1 && g_sale_state == 0 && !g_hire_off && x_on(X_BODY) && !cust_off() ? (SHORT)0x8000 : 0;
    if (vk == VK_GANG_ASK || vk == VK_GANG_AGAIN || vk == VK_GANG_BOSS) {      /* 0.56.0 */
        ULONGLONG now = GetTickCount64(), fired;
        int which = vk == VK_GANG_ASK ? 0 : vk == VK_GANG_AGAIN ? 1 : 2;
        if (g_state != 1 || g_gang_off || !x_on(X_RIVAL)) return 0;
        if (which == 0) g_gang_until = now + 250;
        fired = g_gang_fired[which];
        g_gang_fired[which] = 0;
        return fired != 0 && now - fired < 500 ? (SHORT)0x8000 : 0;
    }
    if (vk == VK_HIRE) {
        ULONGLONG now = GetTickCount64(), fired = g_hire_fired;
        if (g_state != 1 || g_hire_off || !x_on(X_BODY)) return 0;
        g_hire_until = now + 250;
        g_hire_fired = 0;
        return fired != 0 && now - fired < 500 ? (SHORT)0x8000 : 0;
    }
    if (vk >= VK_BODY_DEAD && vk < VK_BODY_DEAD + MAX_BODY) return g_state == 1 && g_body_dead[vk - VK_BODY_DEAD] ? (SHORT)0x8000 : 0;
    if (vk == VK_DEAL_ALIVE) return g_state == 1 && g_sale_state == 0 && g_plug.ent != 0 && g_plug.handle[0] != 0 ? (SHORT)0x8000 : 0;
    if (vk == VK_DEAL) {
        ULONGLONG now = GetTickCount64(), fired = g_deal_fired;
        g_deal_until = now + 250;
        g_deal_slot = &g_plug;
        g_deal_fired = 0;
        return fired != 0 && now - fired < 500 ? (SHORT)0x8000 : 0;
    }
    if (vk == VK_COOK_KNOWN) return g_state == 1 ? (SHORT)0x8000 : 0;
    if (vk == VK_COOK_ALIVE) return g_state == 1 && g_sale_state == 0 && g_cookman.ent != 0 && g_cookman.handle[0] != 0 ? (SHORT)0x8000 : 0;
    if (vk == VK_COOK) {
        ULONGLONG now = GetTickCount64(), fired = g_cook_fired;
        g_deal_until = now + 250;
        g_deal_slot = &g_cookman;
        g_cook_fired = 0;
        return fired != 0 && now - fired < 500 ? (SHORT)0x8000 : 0;
    }
    if (g_unfocused) return 0;          /* a keyboard key, typed into another window */
    return g_key_real ? g_key_real(vk) : 0;
}

/* Takes GetForegroundWindow's place in vise-luau.asi (0.28.1): with no window in front at all
 * (while Windows switches) it would answer "up" before asking whose window it is. */
static HWND WINAPI pad_foreground(void) {
    HWND w = g_fg_real ? g_fg_real() : NULL;
    return w ? w : GetDesktopWindow();
}

/* Takes GetWindowThreadProcessId's place in vise-luau.asi (0.28.1). */
static DWORD WINAPI pad_window_pid(HWND w, LPDWORD pid) {
    DWORD me = GetCurrentProcessId(), got = 0, thread = 0;
    if (g_pid_real && w) thread = g_pid_real(w, &got);
    InterlockedExchange(&g_unfocused, got != me);
    if (pid) *pid = me;
    return thread;
}

/* Says in the log when a DualSense comes or goes (from the game's thread: the log is its). */
static void ds_report(void) {
    LONG link = g_ds_link;
    if (link == g_ds_said) return;
    if (link) logf_("pad: DualSense found (%s)", link == 2 ? "Bluetooth" : "USB");
    else if (g_ds_said > 0) logf_("pad: the DualSense is gone");
    g_ds_said = link;
}

/* ---- Holding the game's own controls while the menu is used with a controller ----
 * The menu's buttons are the game's too (the d-pad, Cross, Circle), so with the menu open every
 * press did something in the game as well. While the menu is open and a controller is in use,
 * drug_menu.luau asks for key code 0xDA every tick (0xDB while you are in a vehicle: what drives
 * it, INPUT_DRIVE in drug_inputs.h, then stays on); for as long as it does, every control of the
 * game is switched off with the game's own script command, which only lasts one frame: nothing
 * can stay off if a script stops. Looking around and the pause menu stay (see drug_inputs.h).
 * After the last request the hold goes on until the pad's buttons are let go (at most a second
 * and a half), so that the press that closed the menu does not reach the game. */
#include "drug_inputs.h"

static void block_controls(void) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t dummy[4] = { 0 };
    NativeCtx ctx;
    ULONGLONG now;
    bool all = true;
    if (g_block_state < 0 || g_state != 1) return;
    now = GetTickCount64();
    if (g_block_until != 0 && now >= g_block_until) {
        pad_read();
        if (g_pad_bits == 0 || now >= g_block_until + 1500) g_block_until = 0;
    }
    if (g_block_until == 0) {
        /* No menu open. With the phone out in a vehicle: only the way out of it is held. */
        if (g_stay_until == 0 || now >= g_stay_until) { g_stay_until = 0; return; }
        all = false;
    }
    memset(&ctx, 0, sizeof ctx);
    ctx.args = args;
    ctx.ret = dummy;
    __try {
        if (!all) {
            args[0] = 0;
            args[1] = INPUT_VEH_EXIT_HASH;
            args[2] = 1;
            ((FnNative)(g_base + RVA_NAT_DISABLE_CONTROL))(&ctx);
        } else for (size_t i = 0; i < sizeof INPUT_HASHES / sizeof INPUT_HASHES[0]; i++) {
            if (g_block_walk) {
                /* Placing a piece: walking stays on. */
                size_t w = 0;
                while (w < sizeof INPUT_WALK / sizeof INPUT_WALK[0] && INPUT_WALK[w] != INPUT_HASHES[i]) w++;
                if (w < sizeof INPUT_WALK / sizeof INPUT_WALK[0]) continue;
            }
            if (g_block_drive) {
                /* In a vehicle: steering, throttle and brake are left to the game. */
                size_t d = 0;
                while (d < sizeof INPUT_DRIVE / sizeof INPUT_DRIVE[0] && INPUT_DRIVE[d] != INPUT_HASHES[i]) d++;
                if (d < sizeof INPUT_DRIVE / sizeof INPUT_DRIVE[0]) continue;
            }
            args[0] = 0;
            args[1] = INPUT_HASHES[i];
            args[2] = 1;
            ((FnNative)(g_base + RVA_NAT_DISABLE_CONTROL))(&ctx);
        }
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        g_block_state = -1;
        logf_("pad: switching the game's controls off faulted; they stay on with the menu open");
        return;
    }
    if (all && g_block_state == 0) {
        g_block_state = 1;
        logf_("pad: the game's controls are held while the menu is open (%d controls)",
              (int)(sizeof INPUT_HASHES / sizeof INPUT_HASHES[0]));
    }
}

/* ---- Selling by locking on to the customer ----
 * The game's own way to deal with a ped: hold the left trigger to lock on to him, and the things
 * you can do appear as prompts (Greet, Antagonize, ...). A sale is one more of those. While you
 * stand with the customer, drug_dropoff.luau asks for key code 0x97 every tick. For as long as it
 * does, this plugin
 *   - asks the game whether the ped you are locked on to (or aiming at) is the customer;
 *   - while you are, shows a prompt of the game's own on the lock-on's Triangle / Y control: it is
 *     made with the commands the game's scripts make theirs with, and its text is written into it
 *     directly (those commands only take texts of the game's own);
 *   - and answers "down" once when you press it. Triangle / Y read from the pad counts as well,
 *     so the sale does not depend on the prompt having been made or being shown.
 * A prompt belongs to the game script that is running when it is made (the plugin's tick runs at
 * the start of one). If the game drops it with that script, it is made again; if none is running,
 * there is no prompt and the pad alone sells.
 * What the prompt is like comes from the script, so it can be changed without a new plugin:
 *     drug_dealer: CUST P <control, 8 hex> <mode: 0, 1 or -1> <attributes, hex> <text, 14 letters at most>
 * control is the game's name for the button: the LOWER-CASE joaat of its INPUT_ name (the game
 * looks controls up that way; with the exact-case hash of the enum list, 871f6d9c, the prompt
 * got no button and was never shown: 0.10.0). 09a92b8b is input_interact_lockon_y. mode goes to
 * _UI_PROMPT_SET_STANDARD_MODE (-1: not called), attributes is a mask of eUIPromptAttribute
 * numbers to switch on (bit n = attribute n).
 * More of the same, for trying out where and how the prompt shows:
 *     drug_dealer: CUST O <type> <priority> <entity: 0 or 1>
 * type goes to _UI_PROMPT_SET_TYPE (ePromptType 0 to 18, -1: not called), priority to
 * _UI_PROMPT_SET_PRIORITY (-1: not called), entity 1 ties the prompt to the customer with
 * _UI_PROMPT_CONTEXT_SET_ENTITY.
 * Why a prompt is not on screen is kept in it by the game (eUIPromptDisableReason); the plugin
 * logs that number whenever it changes while you are locked on. */
#define RVA_NAT_INTERACTION_TARGET  0x04501370ull   /* PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY(0, out handle, 0, 1) */
#define RVA_NAT_TARGETTING_ENTITY   0x045033d0ull   /* PLAYER::IS_PLAYER_TARGETTING_ENTITY(0, entity, 0) */
#define RVA_NAT_PROMPT_BEGIN        0x044fbad0ull   /* HUD::_UI_PROMPT_REGISTER_BEGIN() -> prompt */
#define RVA_NAT_PROMPT_CONTROL      0x0450b7c0ull   /* HUD::_UI_PROMPT_SET_CONTROL_ACTION(prompt, control) */
#define RVA_NAT_PROMPT_ATTRIBUTE    0x0450b760ull   /* HUD::_UI_PROMPT_SET_ATTRIBUTE(prompt, number, on) */
#define RVA_NAT_PROMPT_STANDARD     0x0450bec0ull   /* HUD::_UI_PROMPT_SET_STANDARD_MODE(prompt, 0 or 1) */
#define RVA_NAT_PROMPT_END          0x0450aed0ull   /* HUD::_UI_PROMPT_END_REGISTRATION(prompt) */
#define RVA_NAT_PROMPT_VALID        0x0450b100ull   /* HUD::_UI_PROMPT_IS_VALID(prompt) */
#define RVA_NAT_PROMPT_ENABLED      0x0450b8e0ull   /* HUD::_UI_PROMPT_SET_ENABLED(prompt, on) */
#define RVA_NAT_PROMPT_VISIBLE      0x0450c0f0ull   /* HUD::_UI_PROMPT_SET_VISIBLE(prompt, on) */
#define RVA_NAT_PROMPT_PRESSED      0x0450afe0ull   /* HUD::_UI_PROMPT_IS_JUST_PRESSED(prompt) */
#define RVA_NAT_PROMPT_DELETE       0x0450ae80ull   /* HUD::_UI_PROMPT_DELETE(prompt) */
#define RVA_NAT_PROMPT_TYPE         0x0450c050ull   /* HUD::_UI_PROMPT_SET_TYPE(prompt, type) */
#define RVA_NAT_PROMPT_PRIORITY     0x0450bdc0ull   /* HUD::_UI_PROMPT_SET_PRIORITY(prompt, priority) */
#define RVA_NAT_PROMPT_ENTITY       0x0450ad20ull   /* HUD::_UI_PROMPT_CONTEXT_SET_ENTITY(prompt, entity) */
#define RVA_FN_SCRIPT_HANDLER       0x00a54d90ull   /* the running script's handler, 0 = no script is running */
#define RVA_FN_PROMPT_OBJECT        0x029e8d30ull   /* prompt number -> the prompt itself */
/* The game's script threads: a table of 16-byte entries (id, thread at +8), its size before it.
 * A thread: +0x344 state (7 = ended), +0x348 its id, +0x378 its handler (0 = it has none).
 * The script that is running: thread-local +0x1478 -> its context, the thread at +8 of that. */
#define RVA_SCRIPT_THREADS_SIZE    0x098c1840ull
#define RVA_SCRIPT_THREADS         0x098c1848ull
#define OFF_THREAD_STATE           0x344
#define OFF_THREAD_ID              0x348
#define OFF_THREAD_HANDLER         0x378
#define OFF_TLS_SCRIPT_CONTEXT     0x1478
#define OFF_THREAD_RUN             0x388    /* a script thread's run state: what the game puts in that slot while the script runs */
#define OFF_PROMPT_FLAGS      0x124                 /* bit 1: its looks changed */
#define OFF_PROMPT_TEXT       0xb50                 /* its text: 16 bytes, short ones kept in place */
#define OFF_PROMPT_TEXT_HASH  0xb60
#define OFF_PROMPT_REASON     0xbd8                 /* why it is not shown: eUIPromptDisableReason, 0 = it is */
#define PROMPT_TEXT_MAX  14
#define PROMPT_MAKES_MAX 240                        /* made again this often in a session, then no more */

typedef uint64_t (*FnScriptHandler)(void);
typedef uint64_t (*FnPromptObject)(int32_t prompt);

static struct {
    uint32_t control;
    int      mode;
    uint64_t attributes;
    char     text[PROMPT_TEXT_MAX + 2];
    int      serial;                 /* goes up when any of this changes */
    int      type, priority, entity;   /* "CUST O": -1 / -1 / 0 = left as the game makes it */
} g_pset = { 0x09a92b8bu /* input_interact_lockon_y */, 1, 0x64000ull, "Sell", 1, -1, -1, 0 };

static int        g_prompt_state;    /* 0 = none yet, 1 = made, -1 = cannot be: the pad alone sells */
static int32_t    g_prompt;          /* the game's number for it */
static int        g_prompt_serial, g_prompt_makes, g_prompt_misses;
static bool       g_prompt_shown;
static ULONGLONG  g_prompt_retry, g_sale_quiet;
static bool       g_locked, g_was_y;
static int        g_target;          /* who the prompt is for: 0 the customer, 1 the Plug, 2 a man of your corner crew (0.19.0), 3 a worker (0.47.0), 4 a gang's man (0.56.0) */
static char       g_deal_words[PROMPT_TEXT_MAX + 2] = "Deal";
static char       g_cook_words[PROMPT_TEXT_MAX + 2] = "Supplies";      /* 0.42.0 */

static const char *prompt_words(void) {   /* 0.20.0: was "Hire" */
    if (g_target == 4) return g_gang_boss != 0 && g_gang_slot == g_gang_boss - 1 ? "Talk business" : "Find the boss";
    if (g_target == 3) return "Collect";
    return g_target == 2 ? "Crew" : g_target ? (g_deal_slot == &g_cookman ? g_cook_words : g_deal_words) : g_pset.text;
}
static const Slot *prompt_slot(void) {
    if (g_target == 4) return g_rival[g_gang_slot >= 0 && g_gang_slot < MAX_RIVAL ? g_gang_slot : 0];
    if (g_target == 3) return g_work[g_work_slot >= 0 && g_work_slot < MAX_WORK ? g_work_slot : 0];
    return g_target == 2 ? g_corner[g_hire_slot >= 0 && g_hire_slot < MAX_CORNER ? g_hire_slot : 0] : g_target ? g_deal_slot : &g_cust;
}
static const char *prompt_who(void) {
    if (g_target == 4) return g_gang_boss != 0 && g_gang_slot == g_gang_boss - 1 ? "the gang's leader" : "a gang's man";
    if (g_target == 3) return "a worker";
    return g_target == 2 ? "a man of your crew" : g_target ? (g_deal_slot == &g_cookman ? "the Cook" : "the Plug") : "the customer";
}

/* "T <text>" from drug_plug.luau: what the prompt says when you lock on to the Plug. */
static void deal_text(const char *m) {
    char text[PROMPT_TEXT_MAX + 2] = { 0 };
    size_t n, i;
    if (sscanf_s(m, " %14[^\r\n]", text, (unsigned)sizeof text) != 1) return;
    n = strlen(text);
    while (n > 0 && text[n - 1] == ' ') text[--n] = 0;
    if (n == 0 || n > PROMPT_TEXT_MAX) return;
    for (i = 0; i < n; i++) if (text[i] < 0x20 || text[i] > 0x7e) return;
    {
        char *words = g_for_cook ? g_cook_words : g_deal_words;       /* 0.42.0 */
        if (strcmp(text, words) == 0) return;
        memcpy(words, text, sizeof g_deal_words);
        if (g_target == 1) g_pset.serial++;
        logf_("sale: %s prompt says \"%s\"", g_for_cook ? "the Cook's" : "the Plug's", words);
    }
}
static int        g_lock_said;
static int        g_reason = -2, g_reason_said;   /* the prompt's last logged state, and how often */

static void sale_off(const char *why) {
    g_sale_state = -1;
    g_sale_until = 0;
    logf_("sale: %s; locking on is switched off, the old buttons sell", why);
}

static void prompt_off(const char *why) {
    g_prompt_state = -1;
    logf_("sale: %s; no prompt, the pad's Triangle / Y sells while locked on", why);
}

/* One of the prompt commands: up to three numbers in, one out. */
static bool prompt_call(uint64_t rva, uint64_t a, uint64_t b, uint64_t c, uint64_t *out) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    args[0] = a;
    args[1] = b;
    args[2] = c;
    if (!native_run(rva, args, ret)) return false;
    if (out) *out = ret[0];
    return true;
}

/* "P <control> <mode> <attributes> <text>" from the script. */
static void sale_settings(const char *m) {
    unsigned control = 0;
    int mode = 0;
    unsigned long long attributes = 0;
    char text[PROMPT_TEXT_MAX + 2] = { 0 };
    size_t n, i;
    if (sscanf_s(m, " %8x %d %llx %14[^\r\n]", &control, &mode, &attributes, text, (unsigned)sizeof text) != 4) return;
    n = strlen(text);
    while (n > 0 && text[n - 1] == ' ') text[--n] = 0;
    if (control == 0 || mode < -1 || mode > 1 || n == 0 || n > PROMPT_TEXT_MAX) return;
    for (i = 0; i < n; i++) if (text[i] < 0x20 || text[i] > 0x7e) return;
    attributes &= 0x3fffffffffffffffull;        /* the game has 62 of them */
    if (control == g_pset.control && mode == g_pset.mode && attributes == g_pset.attributes && strcmp(text, g_pset.text) == 0) return;
    g_pset.control = control;
    g_pset.mode = mode;
    g_pset.attributes = attributes;
    memcpy(g_pset.text, text, sizeof g_pset.text);
    g_pset.serial++;
    if (g_prompt_state < 0 && g_sale_state == 0) { g_prompt_state = 0; g_prompt_makes = 0; g_prompt_misses = 0; }   /* a new try */
    logf_("sale: prompt settings: control %08x, mode %d, attributes %llx, text \"%s\"", control, mode, attributes, g_pset.text);
}

/* "O <type> <priority> <entity>" from the script. */
static void sale_options(const char *m) {
    int type = -1, priority = -1, entity = 0;
    if (sscanf_s(m, " %d %d %d", &type, &priority, &entity) != 3) return;
    if (type < -1 || type > 18 || priority < -1 || priority > 100000 || entity < 0 || entity > 1) return;
    if (type == g_pset.type && priority == g_pset.priority && entity == g_pset.entity) return;
    g_pset.type = type;
    g_pset.priority = priority;
    g_pset.entity = entity;
    g_pset.serial++;
    if (g_prompt_state < 0 && g_sale_state == 0) { g_prompt_state = 0; g_prompt_makes = 0; g_prompt_misses = 0; }
    logf_("sale: prompt options: type %d, priority %d, tied to the customer %d", type, priority, entity);
}

/* Writes the text into a prompt that has none yet. The game keeps a text of up to 14 letters
 * in the 16 bytes themselves, the last byte being 0x80 + its length. */
static bool prompt_text(uint64_t obj) {
    uint8_t now[16];
    const char *words = prompt_words();
    size_t n = strlen(words);
    if (n == 0 || n > PROMPT_TEXT_MAX || !rd(obj + OFF_PROMPT_TEXT, now, sizeof now)) return false;
    /* Only over an empty text: no letters kept elsewhere that would be lost. */
    if (!(now[15] & 0x80)) { for (int i = 0; i < 16; i++) if (now[i] != 0) return false; }
    __try {
        uint8_t *p = (uint8_t *)(obj + OFF_PROMPT_TEXT);
        memset(p, 0, 15);
        memcpy(p, words, n);
        p[15] = (uint8_t)(0x80 | n);
        *(uint32_t *)(obj + OFF_PROMPT_TEXT_HASH) = 0x44525547u;   /* not 0, which means "no text" */
        *(uint8_t *)(obj + OFF_PROMPT_FLAGS) |= 2;
    } __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
    return true;
}

/* Is this one of the game's script threads that is alive and has a handler? */
static bool thread_good(uint64_t thread, uint32_t id) {
    uint8_t state = 7;
    uint64_t run;
    if (!(thread > 0x10000 && rd(thread + OFF_THREAD_STATE, &state, 1) && state != 7
          && rd32(thread + OFF_THREAD_ID) == id && rd64(thread + OFF_THREAD_HANDLER) > 0x10000)) return false;
    run = rd64(thread + OFF_THREAD_RUN);                    /* and its run state points back at it */
    return run > 0x10000 && rd64(run + 8) == thread;
}
/* A script thread with a handler: `keep` again if it still is one, else the oldest. */
static uint64_t thread_with_handler(uint32_t keep, uint32_t *id_out, int *count) {
    struct { uint32_t id, pad; uint64_t thread; } e;
    uint32_t size = rd32(g_base + RVA_SCRIPT_THREADS_SIZE), i, best_id = 0;
    uint64_t table = rd64(g_base + RVA_SCRIPT_THREADS), best = 0;
    *count = 0;
    if (size == 0 || size > 65536 || table < 0x10000) return 0;
    for (i = 0; i < size; i++) {
        if (!rd(table + (uint64_t)i * 16, &e, sizeof e)) return 0;
        if (e.id == 0 || !thread_good(e.thread, e.id)) continue;
        (*count)++;
        if (best != 0 && best_id == keep) continue;
        if (best == 0 || e.id == keep || e.id < best_id) { best = e.thread; best_id = e.id; }
    }
    *id_out = best_id;
    return best;
}
static uint32_t g_borrow_id;        /* the script thread the prompt was last made under */
static int      g_borrow_said;

/* HUD::_UI_PROMPT_REGISTER_BEGIN. The game ties a prompt to the script that is running, which
 * it reads from a slot of the thread's own storage. At the plugin's turn that slot differs from
 * session to session: a script without a handler (0.11.1: no prompt, so no Triangle, the whole
 * session), or nothing at all (0.11.2 and 0.12.0, 2026-12-08: the same again). Either way the
 * run state of a script thread that has a handler is put into the slot for this one command,
 * and what was there is put back. */
static bool prompt_begin(uint64_t *number, const char **why) {
    uint64_t handler = 0, block, thread, run, old = 0, seen = 0;
    uint32_t id = 0;
    int count = 0;
    bool ok;
    __try { handler = ((FnScriptHandler)(g_base + RVA_FN_SCRIPT_HANDLER))(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { *why = "asking which script is running faulted"; return false; }
    if (handler > 0x10000) return prompt_call(RVA_NAT_PROMPT_BEGIN, 0, 0, 0, number) ? true : (*why = "making the prompt faulted", false);
    block = rd64((uint64_t)__readgsqword(0x58));
    thread = thread_with_handler(g_borrow_id, &id, &count);
    run = thread ? rd64(thread + OFF_THREAD_RUN) : 0;
    if (block < 0x10000 || run < 0x10000 || !rd(block + OFF_TLS_SCRIPT_CONTEXT, &old, 8)) {
        *why = thread == 0 ? "none of the game's scripts has a handler" : "the game's script slot cannot be read";
        return false;
    }
    ok = false;
    __try {
        *(uint64_t *)(block + OFF_TLS_SCRIPT_CONTEXT) = run;
        seen = ((FnScriptHandler)(g_base + RVA_FN_SCRIPT_HANDLER))();
        /* Only if the game now really sees that script's handler. */
        if (seen > 0x10000 && seen == rd64(thread + OFF_THREAD_HANDLER)) ok = prompt_call(RVA_NAT_PROMPT_BEGIN, 0, 0, 0, number);
    } __except (EXCEPTION_EXECUTE_HANDLER) { ok = false; }
    __try { *(uint64_t *)(block + OFF_TLS_SCRIPT_CONTEXT) = old; } __except (EXCEPTION_EXECUTE_HANDLER) { }
    if (!ok) { *why = seen > 0x10000 ? "making the prompt faulted" : "the game would not take another script as the running one"; return false; }
    if (g_borrow_id != id || g_borrow_said == 0) {
        if (g_borrow_said++ < 6)
            logf_("sale: %s at the plugin's turn; the prompt is made under script thread %u (%d have a handler)",
                  old > 0x10000 ? "the script running has no handler" : "no script is running", id, count);
    }
    g_borrow_id = id;
    return true;
}

/* ---- Props (0.41.0, "i want to actually see the items that are used to cook like the pill
 * press") ----
 *
 *     drug_dealer: PROP S <slot 0..15> <model, 16 hex> <x> <y> <z> <heading in degrees>
 *     drug_dealer: PROP D <slot, -1 = all>
 *
 * S puts an object of that model there (its foot at z, the way the game's own CREATE_OBJECT
 * does), D takes it away. Asked again for the same thing it is kept; a new heading turns it.
 * The model is the 64-bit hash of its name (MurmurHash3 x64, first half, lower case), as for
 * peds and cars.
 *
 * How: the game makes objects through its script command OBJECT::CREATE_OBJECT, which queues
 * the object and answers with a "promise" tied to the script that is running. A plugin has no
 * script, so (as for the prompts above) the run state of one of the game's scripts that has a
 * handler is lent to the slot for that one command. The object is asked for as not networked,
 * not the script's own and not dynamic: it stands still and belongs to nobody, so it stays when
 * that script ends. The object is then looked for at its spot (GET_CLOSEST_OBJECT_OF_TYPE).
 * If the game has one of that model there already (a real cooker in a real kitchen), nothing
 * is made and that one is left alone.
 * 0.41.1: the model. 0.41.0 asked for it the way the Plug's ped and car are asked for (a model
 * "and its look"); seen in the game on 2026-12-13, a cooker's model was not loaded ten seconds
 * later, and the older request then faulted (no crash; props went off for the session). Now it
 * is asked for with the script command for 64-bit models, under the lent script, and "loaded"
 * is read from the model's own record. If that still says no after ten seconds the object is
 * asked for all the same: CREATE_OBJECT queues it, and the queue may do its own loading.
 * Guarded like the other extras: closing right after a prop is asked for switches props off. */
#define RVA_NAT_CREATE_OBJECT    0x04c129c0ull  /* (model 64, x y z in two cells, networked, script's own, -, dynamic, 0, 0, owner, promise kind) */
#define RVA_NAT_CLOSEST_OBJECT   0x04c132f0ull  /* (x y z in two cells, radius, model 64, -, mission only) -> handle */
#define RVA_NAT_FREEZE_ENTITY    0x03c08a00ull  /* ENTITY::FREEZE_ENTITY_POSITION(entity, on) */
#define RVA_NAT_ENTITY_ROTATION  0x03c14d00ull  /* ENTITY::SET_ENTITY_ROTATION(entity, x y z in two cells, order 2, 0) */
/* 0.42.0: ENTITY::SET_ENTITY_COORDS_NO_OFFSET(entity, x y z in two cells, 0, 0, 0, 0.0): the
 * handler carries that command's own number (53e25c7adc65ccae), read from the exe 2026-12-13. */
#define RVA_NAT_COORDS_NO_OFFSET 0x03c136d0ull
#define RVA_NAT_ENTITY_EXISTS    0x03c07510ull  /* ENTITY::DOES_ENTITY_EXIST(entity) */
#define RVA_NAT_REQUEST_MODEL64  0x04461060ull  /* (model 64, 0): what the game's scripts ask a model with; the running script keeps the request */
#define RVA_FN_MODEL_ID_LOADED   0x005f30e0ull  /* is_model_loaded_by_id(model number) -> bool (a flag of the model's record) */
#define RVA_OBJECT_LOCK          0x0aad44e0ull  /* the lock CREATE_OBJECT holds while it works */
#define RVA_FN_LOCK_LEAVE        0x04d9dab0ull  /* (lock): lets it go */
#define OFF_TLS_LOCK_NUMBER      0x1454         /* this thread's number for the game's locks (-1 until its first lock) */
#define OFF_TLS_PROMISES         0x1470         /* where this thread's promises are kept */
#define OFF_PROMISES_FREE        0x1588         /* its free list: index 0xffff in bits 32..47 = none left */
#define PROMISE_KIND_ANY         0x8000002Eull  /* what the game's scripts pass for a promise nobody declared */
/* 0.41.2: "where this thread's promises are kept" is one of four pools of the game, switched on
 * for a thread while it does a piece of work and off again after (a number in the thread's
 * storage: 0-3, 4 = none). At the plugin's turn none is on (seen in the game 2026-12-13: "no
 * room for its answer"). So one is switched on for the create command with the game's own two
 * routines, and off again. Which: the one the lent script's own memory was taken under, if
 * the thread says so, else the first of 0, 1, 2, 3 that has room (the game's own jobs work under
 * 0 or 1; an answer's handle carries its pool's number, bits 28-30, so any of them can be
 * found again). The log says what was found. */
#define OFF_TLS_POOL_NUMBER      0x1458
#define RVA_POOL_TABLE           0x0abc3b80ull  /* + 0xa0 + n * 8: pool n */
#define RVA_FN_POOL_ON           0x00644b10ull  /* (16 bytes to keep what was on, n) */
#define RVA_FN_POOL_OFF          0x00644920ull  /* (those 16 bytes) */
#define OFF_THREAD_POOL_A        0x218          /* a script thread: the pool its stack was taken under (4 once given back) */
#define OFF_THREAD_POOL_B        0x310
#define MAX_PROPS 32     /* 0.44.0: was 16 (a grow room has twelve pots and their plants) */

typedef struct {
    int      state;         /* 0 none, 1 its model is loading, 2 asked for and looked for, 3 there, 4 the game's own one is there */
    uint64_t model;
    uint32_t model_id, token;
    bool     asked_old;
    float    pos[3], heading;
    int      wait, look, fails;
    float    next[3], next_heading;     /* 0.42.0: where it was asked to go while it was still being made */
    bool     moved;
    __declspec(align(16)) uint64_t handle[2];
    /* 0.49.0: worn on you ("PROP A"): the bone (joaat of its name), offset and turn from it, and
     * the ped it was last put on (put on again when you are another ped: respawn, a swap). */
    bool     att;
    uint32_t bone;
    float    aoff[3], arot[3];
    __declspec(align(16)) uint64_t on_ped[2];
    bool     to_cust;       /* 0.51.0: "PROP A ... C": in the drop-off customer's hand, not yours */
} Prop;
static Prop g_prop[MAX_PROPS];
static int  g_prop_said;

/* The slot of the running script is lent one that has a handler (see prompt_begin). True with
 * *block 0: a script with a handler is running anyway, nothing was changed. */
static uint64_t g_lent_thread;      /* the script thread whose run state was lent last (0: none was needed) */
static bool script_lend(uint64_t *block_out, uint64_t *old_out, const char **why) {
    uint64_t handler = 0, block, thread, run, old = 0, seen = 0;
    uint32_t id = 0;
    int count = 0;
    *block_out = *old_out = 0;
    g_lent_thread = 0;
    __try { handler = ((FnScriptHandler)(g_base + RVA_FN_SCRIPT_HANDLER))(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { *why = "asking which script is running faulted"; return false; }
    if (handler > 0x10000) return true;
    block = rd64((uint64_t)__readgsqword(0x58));
    thread = thread_with_handler(g_borrow_id, &id, &count);
    run = thread ? rd64(thread + OFF_THREAD_RUN) : 0;
    if (block < 0x10000 || run < 0x10000 || !rd(block + OFF_TLS_SCRIPT_CONTEXT, &old, 8)) {
        *why = thread == 0 ? "none of the game's scripts has a handler" : "the game's script slot cannot be read";
        return false;
    }
    __try {
        *(uint64_t *)(block + OFF_TLS_SCRIPT_CONTEXT) = run;
        seen = ((FnScriptHandler)(g_base + RVA_FN_SCRIPT_HANDLER))();
    } __except (EXCEPTION_EXECUTE_HANDLER) { seen = 0; }
    if (!(seen > 0x10000 && seen == rd64(thread + OFF_THREAD_HANDLER))) {
        __try { *(uint64_t *)(block + OFF_TLS_SCRIPT_CONTEXT) = old; } __except (EXCEPTION_EXECUTE_HANDLER) { }
        *why = "the game would not take another script as the running one";
        return false;
    }
    g_borrow_id = id;
    g_lent_thread = thread;
    *block_out = block;
    *old_out = old;
    return true;
}
static void script_return(uint64_t block, uint64_t old) {
    if (block == 0) return;
    __try { *(uint64_t *)(block + OFF_TLS_SCRIPT_CONTEXT) = old; } __except (EXCEPTION_EXECUTE_HANDLER) { }
}

static void prop_release_model(Prop *p) {
    if ((p->token & 0x3FFF) != 0) {
        __try { ((FnReleaseModel)(g_base + RVA_FN_RELEASE_MODEL))(&p->token); }
        __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_OBJ, "releasing a prop's model"); }
    }
    p->token = 0;
}

/* The object of the prop's model nearest its spot, within `radius`. */
static bool prop_find(const Prop *p, float radius, uint64_t *h2) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    args[0] = (uint64_t)float_bits(p->pos[0]) | ((uint64_t)float_bits(p->pos[1]) << 32);
    args[1] = float_bits(p->pos[2]);
    args[2] = float_bits(radius);
    args[3] = p->model;
    if (!native_run(RVA_NAT_CLOSEST_OBJECT, args, ret)) { x_fault(X_OBJ, "looking for a prop"); return false; }
    h2[0] = ret[0];
    h2[1] = ret[1];
    return ret[0] != 0;
}

static bool prop_exists(const Prop *p) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    args[0] = p->handle[0];
    args[1] = p->handle[1];
    return native_run(RVA_NAT_ENTITY_EXISTS, args, ret) && (ret[0] & 0xff) != 0;
}

static void prop_turn(const Prop *p) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    args[0] = p->handle[0];
    args[1] = p->handle[1];
    args[2] = 0;                                        /* x and y: upright */
    args[3] = float_bits(p->heading);                   /* z */
    args[4] = 2;
    if (!native_run(RVA_NAT_ENTITY_ROTATION, args, NULL)) x_fault(X_OBJ, "turning a prop");
}

/* 0.42.0: the same piece, asked for somewhere else (drug_cook.luau: you are choosing where it
 * goes by looking there): it is moved, which costs nothing, where 0.41 took it away and made it
 * again. One that the game has been asked for and has not shown yet is moved once it is there. */
static void prop_move(Prop *p, float x, float y, float z, float heading) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    static int said;
    if (p->state == 2) {
        p->next[0] = x; p->next[1] = y; p->next[2] = z;
        p->next_heading = heading;
        p->moved = true;
        return;
    }
    p->pos[0] = x; p->pos[1] = y; p->pos[2] = z;
    p->heading = heading;
    p->moved = false;
    if (p->state != 3) return;              /* its model is loading: it is made at the new place */
    if (!x_on(X_OBJ)) return;
    args[0] = p->handle[0];
    args[1] = p->handle[1];
    args[2] = (uint64_t)float_bits(x) | ((uint64_t)float_bits(y) << 32);
    args[3] = float_bits(z);
    args[7] = float_bits(0.0f);
    if (!native_run(RVA_NAT_COORDS_NO_OFFSET, args, NULL)) { x_fault(X_OBJ, "moving a prop"); return; }
    prop_turn(p);
    if (said++ < 4) logf_("prop %d: moved to %.2f %.2f %.2f, facing %.0f", (int)(p - g_prop), x, y, z, heading);
}

static void prop_drop(Prop *p, bool say) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    int n = (int)(p - g_prop);
    if (p->state == 1 || p->state == 2) prop_release_model(p);
    if (p->state == 3 && p->handle[0] != 0 && prop_exists(p)) {
        args[0] = p->handle[0];
        args[1] = p->handle[1];
        /* 0.50.1 ("i still have the backpaxk"): the game's deferred delete takes a thing away only
         * once nobody sees it, and a bag on your back is always seen. A worn one is taken off you
         * first and put deep under the ground, where it goes at once. */
        if (p->att) {
            /* 0.53.3 ("she drops the bag"): unseen first, so that taking it off the hand shows nothing. */
            native_run(RVA_NAT_ENTITY_VISIBLE, args, NULL);
            if (!native_run(RVA_NAT_DETACH, args, NULL)) x_fault(X_OBJ, "taking a prop off you");
            args[2] = (uint64_t)float_bits(p->pos[0]) | ((uint64_t)float_bits(p->pos[1]) << 32);
            args[3] = float_bits(-250.0f);
            args[7] = float_bits(0.0f);
            if (!native_run(RVA_NAT_COORDS_NO_OFFSET, args, NULL)) x_fault(X_OBJ, "putting a prop away");
            memset(args + 2, 0, 6 * sizeof args[0]);
        }
        if (!native_run(RVA_NAT_DELETE_DEFERRED, args, NULL)) x_fault(X_OBJ, "removing a prop");
        else if (say) logf_("prop %d: removed", n);
    }
    memset(p, 0, sizeof *p);
}

static bool pool_room(uint64_t pool) {
    uint64_t head = 0;
    return pool > 0x10000 && rd(pool + OFF_PROMISES_FREE, &head, 8) && (~head & 0xFFFF00000000ull) != 0;
}

/* Which of the game's pools to use for the command: 0-3, or -1. `own`: the number this thread
 * carries (used first when that pool has room). */
static int pool_choose(uint32_t own) {
    static int said;
    uint64_t table = g_base + RVA_POOL_TABLE + 0xa0, pool[4] = { 0, 0, 0, 0 };
    uint32_t a = 4, b = 4;
    int i, pick = -1;
    for (i = 0; i < 4; i++) pool[i] = rd64(table + (uint64_t)i * 8);
    if (g_lent_thread) { a = rd32(g_lent_thread + OFF_THREAD_POOL_A); b = rd32(g_lent_thread + OFF_THREAD_POOL_B); }
    if (own < 4 && pool_room(pool[own])) pick = (int)own;
    else if (a < 4 && pool_room(pool[a])) pick = (int)a;
    else if (b < 4 && pool_room(pool[b])) pick = (int)b;
    else for (i = 0; i < 4 && pick < 0; i++) if (pool_room(pool[i])) pick = i;
    if (said++ < 3)
        logf_("prop: no pool is set at the plugin's turn (this thread's number is %u); pools with room: %s%s%s%s; the lent script says %u and %u; using %d",
              own, pool_room(pool[0]) ? "0 " : "", pool_room(pool[1]) ? "1 " : "", pool_room(pool[2]) ? "2 " : "", pool_room(pool[3]) ? "3" : "", a, b, pick);
    return pick;
}

/* The game is asked for the object. False: not asked (why), nothing was changed. */
static bool prop_create(Prop *p, const char **why) {
    __declspec(align(16)) uint64_t args[16] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint64_t tls = rd64((uint64_t)__readgsqword(0x58)), lock = g_base + RVA_OBJECT_LOCK;
    uint64_t block = 0, old = 0, held_before, held_after, pool_before = 0, pool_now;
    uint32_t me, depth_before, number_before = 0;
    int pool = -1;
    bool ok, switched = false;
    if (tls < 0x10000 || !rd(tls + OFF_TLS_POOL_NUMBER, &number_before, 4) || !rd(tls + OFF_TLS_PROMISES, &pool_before, 8)) {
        *why = "this thread's storage cannot be read";
        return false;
    }
    if (!script_lend(&block, &old, why)) return false;
    if (!pool_room(pool_before)) {
        /* 0.41.3. Seen in the game (0.41.2, 2026-12-13): the thread's number was 0 and its pool
         * pointer null: no pool is set here at all, and the game's own switch routine would read
         * through that null pointer. So the two fields are set by hand for the one command and
         * put back exactly as they were (that is all the game's routine does when no pool was
         * on). A pool that IS set and is full is left alone. */
        if (pool_before != 0) {
            static int said_full;
            if (said_full++ < 3) logf_("prop: pool %u is on here (at %llx) and has no room", number_before, (unsigned long long)pool_before);
            script_return(block, old);
            *why = "the game has no room for its answer here";
            return false;
        }
        pool = pool_choose(number_before);
        pool_now = pool < 0 ? 0 : rd64(g_base + RVA_POOL_TABLE + 0xa0 + (uint64_t)pool * 8);
        if (pool < 0 || !pool_room(pool_now)) { script_return(block, old); *why = "none of the game's pools has room for its answer"; return false; }
        __try {
            *(uint32_t *)(tls + OFF_TLS_POOL_NUMBER) = (uint32_t)pool;
            *(uint64_t *)(tls + OFF_TLS_PROMISES) = pool_now;
            switched = true;
        } __except (EXCEPTION_EXECUTE_HANDLER) { switched = false; }
        if (!switched) { script_return(block, old); *why = "the game's pool could not be set"; return false; }
    }
    args[0] = p->model;
    args[1] = (uint64_t)float_bits(p->pos[0]) | ((uint64_t)float_bits(p->pos[1]) << 32);
    args[2] = float_bits(p->pos[2]);
    /* 3 networked, 4 the script's own, 6 dynamic, 7 and 8 unknown (0), 9 owner: none */
    args[10] = PROMISE_KIND_ANY;
    held_before = rd64(lock);
    depth_before = rd32(lock + 0x10);
    ok = native_run(RVA_NAT_CREATE_OBJECT, args, ret);
    if (switched) {
        __try {
            *(uint64_t *)(tls + OFF_TLS_PROMISES) = pool_before;
            *(uint32_t *)(tls + OFF_TLS_POOL_NUMBER) = number_before;
        } __except (EXCEPTION_EXECUTE_HANDLER) { }
    }
    script_return(block, old);
    if (!ok) {
        /* It faulted with its lock held: the lock is let go, or the game would hang on it. */
        held_after = rd64(lock);
        me = rd32(tls + OFF_TLS_LOCK_NUMBER);
        if (me != 0xFFFFFFFFu && (uint32_t)(held_after >> 32) == me && ((uint32_t)(held_before >> 32) != me || rd32(lock + 0x10) > depth_before)) {
            __try { ((void (*)(uint64_t))(g_base + RVA_FN_LOCK_LEAVE))(lock); } __except (EXCEPTION_EXECUTE_HANDLER) { }
        }
        *why = "asking the game for the object faulted";
        x_fault(X_OBJ, "asking the game for a prop");
        return false;
    }
    if (pool >= 0) {
        static int said_made;
        if (said_made++ < 3) logf_("prop: asked under pool %d; the answer's handle is %llx", pool, (unsigned long long)ret[0]);
    }
    return true;
}

static void prop_failed(Prop *p, const char *why) {
    int n = (int)(p - g_prop), fails = p->fails + 1;
    uint64_t model = p->model;
    float pos[3], heading = p->heading;
    memcpy(pos, p->pos, sizeof pos);
    prop_release_model(p);
    logf_("prop %d: %s (model %016llx)", n, why, (unsigned long long)model);
    memset(p, 0, sizeof *p);
    /* Kept in mind, so the same ask is not tried over and over. */
    p->model = model;
    memcpy(p->pos, pos, sizeof pos);
    p->heading = heading;
    p->fails = fails;
}

static void prop_make(Prop *p) {
    const char *why = "";
    int n = (int)(p - g_prop);
    __declspec(align(16)) uint64_t h[2] = { 0, 0 };
    if (!p->att && prop_find(p, 0.6f, h)) {
        p->handle[0] = h[0];
        p->handle[1] = h[1];
        p->state = 4;
        prop_release_model(p);
        logf_("prop %d: the game has one of these there already: left as it is", n);
        return;
    }
    if (!x_on(X_OBJ)) { prop_failed(p, "props are off"); return; }
    x_begin(X_OBJ);
    if (!prop_create(p, &why)) { prop_failed(p, why); return; }
    p->state = 2;
    p->look = 860;
    logf_("prop %d: the game was asked for model %016llx at %.1f %.1f %.1f", n, (unsigned long long)p->model, p->pos[0], p->pos[1], p->pos[2]);
}

/* 0.49.0 ("i want to add a full duffelbag and backpack system"): a prop put on you, on a bone
 * of your skeleton. The game's player bags are made for the bones PH_BackpackPlayer and
 * PH_DufflePlayer_SM; when your ped has no such bone, the third spine bone is used. */
#define RVA_NAT_ATTACH_ENTITY    0x03c05b90ull  /* ATTACH_ENTITY_TO_ENTITY(entity, target, bone, offset xy z, rot xy z, 0, 0, collision, 0, order 2) */
#define RVA_NAT_BONE_BY_NAME     0x03c09b00ull  /* GET_ENTITY_BONE_INDEX_BY_NAME(entity, joaat name) -> index or -1 */
#define RVA_NAT_ENTITY_COLLISION 0x03c13540ull  /* SET_ENTITY_COLLISION(entity, on, keep physics) */
#define BONE_SKEL_SPINE3         0x2b3fa955u
static int bone_index(const uint64_t *h2, uint32_t bone) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    args[0] = h2[0];
    args[1] = h2[1];
    args[2] = bone;
    if (!native_run(RVA_NAT_BONE_BY_NAME, args, ret)) return -2;
    return (int)(int32_t)ret[0];
}
static void prop_attach(Prop *p) {
    __declspec(align(16)) uint64_t args[16] = { 0 };
    __declspec(align(16)) uint64_t me[2] = { 0, 0 };
    int n = (int)(p - g_prop), bone;
    static int said, said_c;
    if (p->to_cust) {           /* 0.51.0: the package / cash goes to the customer's hand */
        if (g_cust.ent == 0 || g_cust.handle[0] == 0 || !ped_live(g_cust.ent, g_cust.ent_id)) {
            if (said_c++ < 6) logf_("prop %d: no customer to put it on", n);
            return;
        }
        me[0] = g_cust.handle[0];
        me[1] = g_cust.handle[1];
    } else if (!you_handle(me)) return;
    bone = bone_index(me, p->bone);
    if (bone < 0) {
        int spine = bone_index(me, BONE_SKEL_SPINE3);
        if (said++ < 6) logf_("prop %d: your ped has no bone %08x (%d): the spine bone (%d) is used", n, p->bone, bone, spine);
        bone = spine < 0 ? 0 : spine;
    }
    args[0] = p->handle[0];
    args[1] = p->handle[1];
    args[2] = 0;
    if (!native_run(RVA_NAT_FREEZE_ENTITY, args, NULL)) x_fault(X_OBJ, "letting a prop move");
    args[2] = 0; args[3] = 0;
    if (!native_run(RVA_NAT_ENTITY_COLLISION, args, NULL)) x_fault(X_OBJ, "taking a prop's collision off");
    memset(args, 0, sizeof args);
    args[0] = p->handle[0];
    args[1] = p->handle[1];
    args[2] = me[0];
    args[3] = me[1];
    args[4] = (uint64_t)(uint32_t)bone;
    args[5] = (uint64_t)float_bits(p->aoff[0]) | ((uint64_t)float_bits(p->aoff[1]) << 32);
    args[6] = float_bits(p->aoff[2]);
    args[7] = (uint64_t)float_bits(p->arot[0]) | ((uint64_t)float_bits(p->arot[1]) << 32);
    args[8] = float_bits(p->arot[2]);
    args[13] = 2;
    if (!native_run(RVA_NAT_ATTACH_ENTITY, args, NULL)) { x_fault(X_OBJ, "putting a prop on you"); return; }
    p->on_ped[0] = me[0];
    p->on_ped[1] = me[1];
    logf_("prop %d: put on %s, bone %08x = index %d, offset %.2f %.2f %.2f, turned %.0f %.0f %.0f", n, p->to_cust ? "the customer" : "you", p->bone, bone,
          p->aoff[0], p->aoff[1], p->aoff[2], p->arot[0], p->arot[1], p->arot[2]);
}

static void prop_step_one(Prop *p) {
    __declspec(align(16)) uint64_t h[2] = { 0, 0 };
    int n = (int)(p - g_prop);
    uint8_t loaded = 0;
    if (p->state == 1) {
        if ((p->model_id & 0x3FFFFF) == 0x3FFFFF) {       /* 0.42.1: no number yet */
            uint32_t id = 0x3FFFFF;
            if (p->wait % 6 == 0) {
                __try {
                    ((FnModelId)(g_base + RVA_FN_MODEL_ID))(p->model, &id, 0);
                    if ((id & 0x3FFFFF) == 0x3FFFFF) ((FnModelId)(g_base + RVA_FN_MODEL_ID))(p->model, &id, 1);
                } __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_OBJ, "looking a prop's model up"); prop_failed(p, "its model could not be looked up"); return; }
            }
            if ((id & 0x3FFFFF) == 0x3FFFFF) {
                if (--p->wait <= 0) { prop_failed(p, "the game does not know that model (asked for by its name for ten seconds, no number came)"); return; }
                if (p->wait % 60 == 30) {                  /* asked again, as the game's scripts do every frame */
                    __declspec(align(16)) uint64_t args[8] = { 0 };
                    uint64_t block = 0, old = 0;
                    const char *why = "";
                    if (script_lend(&block, &old, &why)) {
                        args[0] = p->model;
                        if (!native_run(RVA_NAT_REQUEST_MODEL64, args, NULL)) x_fault(X_OBJ, "asking for a prop's model");
                        script_return(block, old);
                    }
                }
                return;
            }
            logf_("prop %d: model %016llx is number %x now (after %d ticks)", n, (unsigned long long)p->model, id, 430 - p->wait);
            p->model_id = id;
            p->wait = 430;
        }
        __try { loaded = ((uint8_t (*)(uint32_t))(g_base + RVA_FN_MODEL_ID_LOADED))(p->model_id); }
        __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_OBJ, "checking a prop's model"); prop_failed(p, "its model could not be checked"); return; }
        if (loaded) { logf_("prop %d: its model is loaded (after %d ticks)", n, 430 - p->wait); prop_make(p); return; }
        if (--p->wait > 0) return;
        logf_("prop %d: its model does not say it is loaded after ten seconds: the object is asked for all the same", n);
        prop_make(p);
    } else if (p->state == 2) {
        if (p->look % 5 == 0 && prop_find(p, 1.5f, h)) {
            __declspec(align(16)) uint64_t args[8] = { 0 };
            p->handle[0] = h[0];
            p->handle[1] = h[1];
            p->state = 3;
            p->fails = 0;
            logf_("prop %d: there (after %d ticks)", n, 860 - p->look);
            if (p->att) { prop_attach(p); return; }      /* 0.49.0 */
            args[0] = h[0];
            args[1] = h[1];
            args[2] = 1;
            if (!native_run(RVA_NAT_FREEZE_ENTITY, args, NULL)) x_fault(X_OBJ, "fixing a prop in place");
            prop_turn(p);
            if (p->moved) prop_move(p, p->next[0], p->next[1], p->next[2], p->next_heading);
            return;
        }
        if (--p->look <= 0) prop_failed(p, "the game was asked for it, but none appeared in twenty seconds");
    } else if (p->state == 3 && g_tick % 129 == n) {
        if (!prop_exists(p)) { logf_("prop %d: the game took it away", n); memset(p, 0, sizeof *p); }
    } else if (p->state == 3 && p->att && !p->to_cust && g_tick % 43 == n % 43) {
        __declspec(align(16)) uint64_t me[2] = { 0, 0 };
        if (you_handle(me) && (me[0] != p->on_ped[0] || me[1] != p->on_ped[1])) prop_attach(p);   /* you are another ped now */
    }
}
static void prop_step(void) {
    int i;
    if (g_state != 1) return;
    for (i = 0; i < MAX_PROPS; i++) if (g_prop[i].state != 0) prop_step_one(&g_prop[i]);
    cust_clip_step();       /* 0.51.0 */
}

static void prop_ask(Prop *p) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    uint32_t id = 0x3FFFFF;
    uint64_t block = 0, old = 0;
    const char *why = "";
    int n = (int)(p - g_prop);
    bool ok;
    x_begin(X_OBJ);
    __try {
        ((FnModelId)(g_base + RVA_FN_MODEL_ID))(p->model, &id, 0);
        if ((id & 0x3FFFFF) == 0x3FFFFF) ((FnModelId)(g_base + RVA_FN_MODEL_ID))(p->model, &id, 1);
    } __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_OBJ, "looking a prop's model up"); prop_failed(p, "its model could not be looked up"); return; }
    /* 0.42.1: a model the game has no number for yet (seen in the game: the pill press at a
     * kitchen, "the game does not know that model") is asked for all the same. The game's own
     * request (RVA 0x1947800) looks the number up, goes on without one and asks by the 64-bit
     * name; the number is looked up again while waiting (prop_step_one). */
    if (!script_lend(&block, &old, &why)) { prop_failed(p, why); return; }
    args[0] = p->model;
    ok = native_run(RVA_NAT_REQUEST_MODEL64, args, NULL);
    script_return(block, old);
    if (!ok) { x_fault(X_OBJ, "asking for a prop's model"); prop_failed(p, "its model could not be asked for"); return; }
    p->model_id = id;
    p->token = 0;
    p->state = 1;
    p->wait = 430;
    if ((id & 0x3FFFFF) == 0x3FFFFF) logf_("prop %d: model %016llx has no number yet: asked for by its name, waiting for the game to bring it in", n, (unsigned long long)p->model);
    else logf_("prop %d: model %016llx is number %x, asked for", n, (unsigned long long)p->model, id);
}

static void handle_prop(const char *m) {
    char hex[24];
    int slot = -2, i;
    float x = 0, y = 0, z = 0, heading = 0;
    uint64_t model;
    Prop *p;
    if (g_state != 1) return;
    if (m[0] == 'D') {
        if (sscanf_s(m + 1, " %d", &slot) != 1 || slot < -1 || slot >= MAX_PROPS) return;
        for (i = 0; i < MAX_PROPS; i++) if (slot < 0 || slot == i) prop_drop(&g_prop[i], true);
        return;
    }
    if (m[0] == 'A') {      /* 0.49.0: A <slot> <bone, 8 hex> <offset x y z> <turn x y z> [C] (0.51.0: C = the customer) */
        char bh[12], who = 0;
        float o[3], r[3];
        int got = sscanf_s(m + 1, " %d %8s %f %f %f %f %f %f %c", &slot, bh, (unsigned)sizeof bh, &o[0], &o[1], &o[2], &r[0], &r[1], &r[2], &who, 1);
        if (got != 8 && got != 9) return;
        if (slot < 0 || slot >= MAX_PROPS) return;
        for (i = 0; i < 3; i++) if (!(o[i] > -3.0f && o[i] < 3.0f) || !(r[i] > -720.0f && r[i] < 720.0f)) return;
        p = &g_prop[slot];
        {
            uint32_t bone = (uint32_t)strtoul(bh, NULL, 16);
            bool cust = got == 9 && who == 'C';
            bool same = p->att && p->bone == bone && p->to_cust == cust && memcmp(p->aoff, o, sizeof o) == 0 && memcmp(p->arot, r, sizeof r) == 0;
            p->att = true;
            p->to_cust = cust;
            p->bone = bone;
            memcpy(p->aoff, o, sizeof o);
            memcpy(p->arot, r, sizeof r);
            if (p->state == 3 && !same) prop_attach(p);
        }
        return;
    }
    if (m[0] != 'S' || sscanf_s(m + 1, " %d %16s %f %f %f %f", &slot, hex, (unsigned)sizeof hex, &x, &y, &z, &heading) != 6) return;
    if (slot < 0 || slot >= MAX_PROPS || strlen(hex) != 16) return;
    model = _strtoui64(hex, NULL, 16);
    if (model == 0 || !(x > -100000.0f && x < 100000.0f && y > -100000.0f && y < 100000.0f && z > -2000.0f && z < 2700.0f)) return;
    if (!(heading > -720.0f && heading < 720.0f)) heading = 0;
    p = &g_prop[slot];
    if (p->att && p->model == model && p->state >= 1 && p->state <= 3) return;     /* 0.49.0: worn: it goes where you go */
    if (p->model == model && p->state == 0 && p->fails >= 3) return;              /* 0.49.0: it would not come, wherever asked */
    if (p->model == model && fabsf(p->pos[0] - x) < 0.05f && fabsf(p->pos[1] - y) < 0.05f && fabsf(p->pos[2] - z) < 0.05f) {
        if (p->state == 0 && p->fails >= 3) return;                     /* it would not come: not again this session */
        if (p->state != 0) {
            if (fabsf(p->heading - heading) > 0.5f) { p->heading = heading; if (p->state == 3) prop_turn(p); }
            return;
        }
    } else if (p->model == model && p->state >= 1 && p->state <= 3 && fabsf(p->pos[0] - x) < 60.0f && fabsf(p->pos[1] - y) < 60.0f) {
        prop_move(p, x, y, z, heading);      /* 0.42.0 */
        return;
    } else {
        prop_drop(p, false);
    }
    if (!x_on(X_OBJ)) {
        if (g_prop_said++ == 0) logf_("prop: props are switched off (delete scripts\\.data\\drug_extras.off to try again)");
        return;
    }
    i = p->fails;
    memset(p, 0, sizeof *p);
    p->fails = i;
    p->model = model;
    p->pos[0] = x; p->pos[1] = y; p->pos[2] = z;
    p->heading = heading;
    prop_ask(p);
}

/* ==== 0.50.0: the bag's straps ("no straps") ================================================
 *     drug_dealer: WEAR <a man's item, 8 hex> <a woman's item, 8 hex>      (0 0 = take them off)
 *
 * The bag on your back (0.49.0, "PROP A") is a prop: the bag alone. In this game a carried bag's
 * straps are a clothes item of their own (category "bagstraps"); which one goes with the meshes
 * bagstrapbackpack_mr1_001 / _fr1_001 etc. was read from the clothes catalogue dumped on
 * 2026-12-09. The item for your ped's sex is put on (PED::IS_PED_MALE: never a woman's item on a
 * man), the way 0.13.3 to 0.13.9 put them on and the game showed them: the item is asked to load,
 * then applied through the game's dress routine entered behind its first instructions (the
 * Protagonist Swap mod hooks its start and would turn the request into its own look). Whether
 * they are on is read from the ped's outfit records; if the game drops them (a reload, a new
 * look) they are put on again, a few times at most. Taken off by the game's take-off. */
#define RVA_FN_DRESS        0x02778520ull   /* (ped, the item's 12 bytes, queued 1 / at once 0, 0, 0, 0, 32 zero bytes, 32 zero bytes) -> not 0: taken */
#define RVA_FN_WEAR_RECORD  0x02778940ull   /* (the item's 12 bytes) -> its outfit record, 0 = not loaded */
#define RVA_FN_WEAR_DATA    0x00fe83b0ull   /* (entity id) -> the ped's clothes data: records' count +0x154, pointers +0x158 */
#define RVA_FN_TAKE_OFF     0x02f7fb70ull   /* (ped, item, 0): the game's take-off */
#define RVA_FN_WEAR_KIND    0x04ead9e0ull   /* (the model's type) -> a flag; the items' "type" is that flag turned round */
#define RVA_FN_WEAR_ITEM    0x01a67930ull   /* (12 bytes out, item, type, variation 0): the first word 0 = no such item for this type */
#define RVA_FN_WEAR_COMP    0x050a16e0ull   /* (entity id) -> what the ped wears */
#define RVA_FN_WEAR_COMING  0x008746b0ull   /* (that, item) -> not 0 while the item is still loading */
#define RVA_FN_WEAR_LOAD    0x007a0e80ull   /* asks for the item to load */
#define RVA_FN_WEAR_LOADED  0x019e4dd0ull   /* (the item's 12 bytes) -> not 0 once it has loaded */
#define RVA_FN_WEAR_REMOVE  0x019e50c0ull   /* (entity id, item, 0): takes it off the ped */
#define RVA_NAT_IS_PED_MALE 0x04bd10a0ull   /* PED::IS_PED_MALE(ped) -> bool */
#define OFF_MODEL_TYPE      0x264

typedef uint8_t  (*FnDress)(uint64_t ped, const void *item12, uint8_t queued, uint32_t zero, uint64_t zero5, uint64_t zero6, const void *zero32a, const void *zero32b);
typedef uint64_t (*FnWearRecord)(const void *item12);
typedef uint64_t (*FnWearData)(uint32_t ent_id);
typedef void    *(*FnWearLoad)(void *out12, const void *item12, uint32_t zero, const void *zero16, const void *zero32a, const void *zero32b);
typedef uint8_t  (*FnWearLoaded)(const void *item12);
typedef void     (*FnWearRemove)(uint32_t ent_id, uint32_t item, uint8_t zero);
typedef void     (*FnTakeOff)(uint64_t ped, uint32_t item, uint64_t inv_item);
typedef uint8_t  (*FnWearKind)(uint32_t model_type);
typedef void    *(*FnWearItem)(void *out12, uint32_t item, uint8_t type, uint32_t variation);
typedef uint64_t (*FnWearComp)(uint32_t ent_id);
typedef uint64_t (*FnWearComing)(uint64_t comp, uint32_t item);

static uint32_t g_wear_man, g_wear_woman;   /* what the script asks for (0 0: nothing) */
static uint32_t g_wear_on;                  /* the item this plugin put on */
static uint64_t g_wear_ped;                 /* the ped it is on */
static uint32_t g_wear_item;                /* the item being put on */
static int      g_wear_stage, g_wear_wait, g_wear_tries, g_wear_look;
/* 0.58.3 (players: "my character became invisible (with only the bag visible), only way to fix it
 * is to put on glasses / hat and put them off", "it even happened while I was doing parachute and
 * that just stopped the animation", "it removes the straps but changes the body shape to
 * vanilla"). Every time the game took the straps off, this put them on again through the dress
 * routine, six times and then, once they had been seen on you, six times more, for ever: with a
 * parachute pack, one of the game's own bags or another mod's character on you that is a fight
 * over your clothes, each round a new build of your look, and a look that never finishes building
 * is a body that is not drawn. Now:
 *   - nothing is put on or taken off while you are in the air, falling, swimming or knocked
 *     down, or while your look is still loading (PED::IS_PED_READY_TO_RENDER);
 *   - after the game takes them off they come back only once your look has been left alone for
 *     ten seconds, six times at most for one bag; taken off three times running right after they
 *     went on = something else dresses you: they are left off until the game is started again;
 *   - they go on "queued" only (the game's own way), never "at once";
 *   - straps that are no longer on you are not "taken off" (that take-off built your look anew
 *     for nothing), and straps you already wear are not put on a second time;
 *   - a look that has not finished loading eight seconds after the straps went on: they are
 *     taken off again (what putting glasses on and off does) and left off for this session. */
#define RVA_NAT_PED_READY     0x04bd14f0ull   /* PED::IS_PED_READY_TO_RENDER(ped) -> bool */
#define RVA_NAT_CHUTE_FALL    0x04bd0bf0ull   /* PED::IS_PED_IN_PARACHUTE_FREE_FALL(ped) -> bool */
#define RVA_NAT_PED_FALLING   0x04bd0500ull   /* PED::IS_PED_FALLING(ped) -> bool */
#define RVA_NAT_ENT_IN_AIR    0x03c0ded0ull   /* ENTITY::IS_ENTITY_IN_AIR(entity) -> bool */
#define RVA_NAT_PED_SWIMMING  0x04bd1ab0ull   /* PED::IS_PED_SWIMMING(ped) -> bool */
#define RVA_NAT_PED_RAGDOLL   0x04bd1410ull   /* PED::IS_PED_RAGDOLL(ped) -> bool */
#define WEAR_QUIET_FIRST  9     /* wear_steps (a third of a second each) of a look left alone before the straps go on */
#define WEAR_QUIET_AGAIN  30    /* ... before they go on again after the game took them off */
#define WEAR_SOON         90    /* taken off within this many steps of going on: something undid it */
#define WEAR_AGAIN_MAX    6     /* times they come back for one bag */
/* 0.58.7 (the user: "the straps dissapear for a couple seconds when i put a hat or glasses on").
 * A hat, glasses, a shop: the game builds your look anew and the straps are not in it. That was
 * seen only at the next ten-second look, and they came back after ten more seconds of a look
 * left alone; six such changes with one bag on and they stayed off. Now:
 *   - a change of your clothes is looked at at once (the look's number changes: wear_sig);
 *   - straps that had been on for WEAR_SOON steps or more when the game took them off come back
 *     once your look has been left alone for a second (still never in the air, mid-load ...);
 *     taken off sooner than that, the ten seconds stand: that may be a fight;
 *   - straps that stayed on for 2 * WEAR_SOON steps start the count of six anew;
 *   - "three times running right after they went on" means within WEAR_UNDONE steps (was
 *     WEAR_SOON: trying a few hats on could end the straps for the session). */
#define WEAR_QUIET_BACK   3     /* steps of a look left alone before they come back after a change of clothes ... */
#define WEAR_BACK_MS      700   /* ... and this long by the clock: a step is shorter at a high frame rate */
#define WEAR_UNDONE       30    /* taken off within this many steps of going on: something undid it */
#define WEAR_PEEK         15    /* steps of looking at every step after your clothes changed */
static int       g_wear_peek;
static ULONGLONG g_wear_moved;  /* when your look last changed, or the moment was not a calm one */
/* 0.58.8 (the user, on 0.58.7: "Still slow"; they had put a mask on ten seconds after the straps
 * went on, so "on for a while" did not hold and the ten seconds stood). What tells a change of
 * clothes from a fight is not the time but the clothes: a fight puts back the look you had when
 * the straps went on, a hat or glasses make another look. So what you wear, the straps apart, is
 * kept as one number when they go on (wear_rest), and when the game takes them off:
 *   - other clothes than then: they come back after the short wait, whenever it was, and it
 *     counts neither towards the six nor towards "three times running" (twelve such in a row
 *     with no half minute of straps staying on in between: counted like the rest from there);
 *   - the same clothes: as before (the ten seconds, the counts).
 * The look is read again when the short wait is over, for a change that was still being built
 * when the straps were missed. And the log says how long they were off. */
#define WEAR_CHANGE_MAX   12
static uint64_t  g_wear_base;   /* what you wore, the straps apart, when they went on (0: not known) */
static int       g_wear_changes, g_wear_counted;
static ULONGLONG g_wear_gone;   /* when they were missed */
static int      g_wear_quiet, g_wear_need = WEAR_QUIET_FIRST, g_wear_since = 100000, g_wear_drops, g_wear_undone;
static int      g_wear_unready, g_wear_hold, g_wear_off_session, g_wear_told, g_wear_notready;
static uint64_t g_wear_sig;
static uint32_t g_wear_last;                /* the last item put on anybody (a character you switched away from may still wear it) */
static int      g_dress_mode;               /* 0.58.4: 0 = through another mod's hook when modmee is loaded, past it otherwise; 1 always past; 2 always through */
static int      g_dress_told = -1;
static __declspec(align(32)) uint8_t g_wear_h[32];
static uint8_t *g_dress_stub;
static int      g_dress_state;              /* 0 not looked at, 1 the stub is used, -1 the routine is called as it is */

static bool wear_handle(uint64_t ped, uint32_t item, uint8_t *h32) {
    uint64_t model = rd64(ped + OFF_ENTITY_MODEL);
    uint32_t first = 0;
    if (model <= 0x10000) return false;
    memset(h32, 0, 32);
    __try {
        uint8_t type = (uint8_t)(((FnWearKind)(g_base + RVA_FN_WEAR_KIND))(rd32(model + OFF_MODEL_TYPE)) ^ 1);
        ((FnWearItem)(g_base + RVA_FN_WEAR_ITEM))(h32, item, type, 0);
    } __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_WEAR, "asking the game about the straps"); return false; }
    memcpy(&first, h32, 4);
    if (first == 0) return false;
    h32[10] = 0xf;                      /* every level of detail, as the game's own routine sets it */
    return true;
}

/* 1 = the ped wears it, 2 = still coming, 0 = neither, -1 = it could not be told. */
static int wear_worn(uint64_t ped, uint32_t item) {
    __declspec(align(32)) uint8_t h[32];
    uint64_t comp = 0, data = 0, record = 0, arr, coming = 0;
    uint32_t n, i;
    if (!wear_handle(ped, item, h)) return -1;
    __try {
        record = ((FnWearRecord)(g_base + RVA_FN_WEAR_RECORD))(h);
        data = ((FnWearData)(g_base + RVA_FN_WEAR_DATA))(rd32(ped + OFF_PED_ENTITY_ID));
        comp = ((FnWearComp)(g_base + RVA_FN_WEAR_COMP))(rd32(ped + OFF_PED_ENTITY_ID));
        if (comp > 0x10000) coming = ((FnWearComing)(g_base + RVA_FN_WEAR_COMING))(comp, item);
    } __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_WEAR, "looking at what you wear"); return -1; }
    if (data <= 0x10000) return -1;
    n = rd32(data + 0x154);
    arr = rd64(data + 0x158);
    if (record > 0x10000 && n <= 64 && arr > 0x10000)
        for (i = 0; i < n; i++) if (rd64(arr + (uint64_t)i * 8) == record) return 1;
    return coming != 0 ? 2 : 0;
}

static int wear_loaded(const uint8_t *h32, bool ask) {
    __declspec(align(32)) uint8_t out[32], zero16[32], zero_a[32], zero_b[32];
    uint8_t loaded = 0;
    memset(out, 0, sizeof out); memset(zero16, 0, sizeof zero16);
    memset(zero_a, 0, sizeof zero_a); memset(zero_b, 0, sizeof zero_b);
    __try {
        loaded = ((FnWearLoaded)(g_base + RVA_FN_WEAR_LOADED))(h32);
        if (!loaded && ask) ((FnWearLoad)(g_base + RVA_FN_WEAR_LOAD))(out, h32, 0, zero16, zero_a, zero_b);
    } __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_WEAR, "loading the straps"); return -1; }
    return loaded ? 1 : 0;
}

/* The dress routine, entered behind its first instructions (19 bytes that move nothing that
 * depends on where they stand): a hook another mod put at its start is passed by. */
static FnDress wear_dress_past(void) {
    static const uint8_t first[19] = { 0x41, 0x57, 0x41, 0x56, 0x41, 0x55, 0x41, 0x54, 0x56, 0x57, 0x55, 0x53,
                                       0x48, 0x81, 0xec, 0x08, 0x01, 0x00, 0x00 };
    static const uint8_t next[6] = { 0x48, 0x89, 0xce, 0x49, 0x89, 0xd6 };
    uint8_t now[25];
    uint64_t to = g_base + RVA_FN_DRESS + sizeof first;
    if (g_dress_state == 1) return (FnDress)g_dress_stub;
    if (g_dress_state == -1) return (FnDress)(g_base + RVA_FN_DRESS);
    g_dress_state = -1;
    if (!rd(g_base + RVA_FN_DRESS, now, sizeof now) || memcmp(now + sizeof first, next, sizeof next) != 0) {
        logf_("straps: the game's dress routine does not read as this plugin knows it; it is called as it is");
        return (FnDress)(g_base + RVA_FN_DRESS);
    }
    g_dress_stub = (uint8_t *)VirtualAlloc(NULL, 64, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE);
    if (!g_dress_stub) return (FnDress)(g_base + RVA_FN_DRESS);
    memcpy(g_dress_stub, first, sizeof first);
    g_dress_stub[19] = 0xff; g_dress_stub[20] = 0x25;          /* jmp [rip + 0] */
    memset(g_dress_stub + 21, 0, 4);
    memcpy(g_dress_stub + 25, &to, 8);
    FlushInstructionCache(GetCurrentProcess(), g_dress_stub, 64);
    g_dress_state = 1;
    if (memcmp(now, first, sizeof first) != 0)
        logf_("straps: another mod has a hook on the game's dress routine (it starts %02x %02x %02x %02x %02x): they go in past it",
              now[0], now[1], now[2], now[3], now[4]);
    else logf_("straps: nothing has a hook on the game's dress routine");
    return (FnDress)g_dress_stub;
}

static FnDress wear_dress_fn(void) {
    bool through = g_dress_mode == 2 || (g_dress_mode == 0 && GetModuleHandleA("modmee.asi") != NULL);
    if (g_dress_told != (through ? 1 : 0)) {
        g_dress_told = through ? 1 : 0;
        if (through) logf_("straps: they go on through the game's dress routine from its start%s: a mod with a hook there (modmee's dress gate) sees them and can keep them with its look",
                           g_dress_mode == 2 ? " (asked for by the script)" : " (modmee is loaded)");
        else if (g_dress_mode == 1) logf_("straps: they go in past any hook on the game's dress routine (asked for by the script)");
    }
    if (through) return (FnDress)(g_base + RVA_FN_DRESS);
    return wear_dress_past();
}

static int wear_apply(uint64_t ped, bool queued) {
    __declspec(align(32)) uint8_t h[32], zero_a[32], zero_b[32];
    FnDress dress = wear_dress_fn();
    uint8_t ok = 1;
    memcpy(h, g_wear_h, sizeof h);
    memset(zero_a, 0, sizeof zero_a); memset(zero_b, 0, sizeof zero_b);
    x_begin(X_WEAR);
    __try { ok = dress(ped, h, queued ? 1 : 0, 0, 0, 0, zero_a, zero_b); }
    __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_WEAR, "putting the straps on you"); return -1; }
    return ok ? 1 : 0;
}

static void wear_remove(uint64_t ped, uint32_t item) {
    x_begin(X_WEAR);
    __try { ((FnTakeOff)(g_base + RVA_FN_TAKE_OFF))(ped, item, 0); }
    __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_WEAR, "taking the straps off you"); return; }
    if (wear_worn(ped, item) != 1) return;
    __try { ((FnWearRemove)(g_base + RVA_FN_WEAR_REMOVE))(rd32(ped + OFF_PED_ENTITY_ID), item, 0); }
    __except (EXCEPTION_EXECUTE_HANDLER) { x_fault(X_WEAR, "taking the straps off you"); }
}

/* 1 yes, 0 no, -1 the game did not answer. */
static int wear_ask(const uint64_t *me, uint64_t rva) {
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    if (!handle_native(me, rva, 0, 0, ret)) return -1;
    return (ret[0] & 0xff) != 0 ? 1 : 0;
}

/* What you wear, as one number: it changes when the game (or anything else) dresses you. */
static uint64_t wear_sig(uint64_t ped) {
    uint64_t data = 0, arr, sig;
    uint32_t n, i;
    __try { data = ((FnWearData)(g_base + RVA_FN_WEAR_DATA))(rd32(ped + OFF_PED_ENTITY_ID)); }
    __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
    if (data <= 0x10000) return 0;
    n = rd32(data + 0x154);
    arr = rd64(data + 0x158);
    if (n > 64 || arr <= 0x10000) return 0;
    sig = 1469598103934665603ull ^ n;
    for (i = 0; i < n; i++) sig = (sig ^ rd64(arr + (uint64_t)i * 8)) * 1099511628211ull;
    return sig | 1;
}

/* 0.58.8: what you wear apart from that item, as one number that does not go by the order. */
static uint64_t wear_rest(uint64_t ped, uint32_t item) {
    __declspec(align(32)) uint8_t h[32];
    uint64_t data = 0, record = 0, arr, r, sum = 0;
    uint32_t n, i, k = 0;
    if (!wear_handle(ped, item, h)) return 0;
    __try {
        record = ((FnWearRecord)(g_base + RVA_FN_WEAR_RECORD))(h);
        data = ((FnWearData)(g_base + RVA_FN_WEAR_DATA))(rd32(ped + OFF_PED_ENTITY_ID));
    } __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
    if (data <= 0x10000) return 0;
    n = rd32(data + 0x154);
    arr = rd64(data + 0x158);
    if (n > 64 || arr <= 0x10000) return 0;
    for (i = 0; i < n; i++) {
        r = rd64(arr + (uint64_t)i * 8);
        if (r == record && record > 0x10000) continue;
        r ^= r >> 33; r *= 0xff51afd7ed558ccdull; r ^= r >> 29;
        sum += r; k++;
    }
    return ((sum ^ ((uint64_t)k << 56)) | 1);
}

static void handle_wear(const char *m) {
    unsigned a = 0, b = 0;
    int mode = 0, n = sscanf_s(m, "%x %x %d", &a, &b, &mode);
    if (n < 2) return;
    if (n < 3 || mode < 0 || mode > 2) mode = 0;
    if (mode != g_dress_mode) {                                                  /* another way in: a new start */
        g_dress_mode = mode;
        g_wear_tries = 0; g_wear_drops = 0; g_wear_undone = 0; g_wear_off_session = 0; g_wear_need = WEAR_QUIET_FIRST;
    }
    if (a != g_wear_man || b != g_wear_woman) {
        g_wear_tries = 0; g_wear_look = 0;
        g_wear_drops = 0; g_wear_need = WEAR_QUIET_FIRST; g_wear_told = 0;       /* another bag: a new count */
    }
    g_wear_man = a;
    g_wear_woman = b;
}

/* Every ten ticks. */
static void wear_step(void) {
    __declspec(align(16)) uint64_t me[2] = { 0, 0 };
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint64_t ped = 0, sig;
    uint32_t want;
    bool male, calm, back, changed;
    uint64_t rest;
    int w, ready;
    if (g_state != 1 || !x_on(X_WEAR) || (g_wear_man == 0 && g_wear_on == 0 && g_wear_last == 0)) return;
    if (!you_handle(me) || !call_entity(me, &ped) || ped <= 0x10000) return;
    if (g_wear_on != 0 && ped != g_wear_ped) {              /* another ped: a respawn, a swap */
        g_wear_on = 0; g_wear_stage = 0; g_wear_tries = 0;
        g_wear_drops = 0; g_wear_need = WEAR_QUIET_FIRST;
    }
    args[0] = me[0]; args[1] = me[1];
    if (!native_run(RVA_NAT_IS_PED_MALE, args, ret)) { x_fault(X_WEAR, "asking whether you are a man"); return; }
    male = (ret[0] & 0xff) != 0;
    want = g_wear_off_session ? 0 : male ? g_wear_man : g_wear_woman;

    /* Is this a moment to touch your clothes? And has your look been left alone? */
    ready = wear_ask(me, RVA_NAT_PED_READY);
    if (ready != 0) g_wear_notready = 0;
    else if (g_wear_on == 0 && g_wear_stage == 0 && ++g_wear_notready >= 180) {     /* "not ready" for a minute with nothing of ours on: */
        if (g_wear_notready == 180) logf_("straps: the game has said for a minute that your look is not ready, with no straps on: that answer is not waited for");
        g_wear_notready = 181;
        ready = -1;                                                                 /* this answer cannot be gone by */
    }
    calm = ready != 0 && wear_ask(me, RVA_NAT_ENT_IN_AIR) != 1 && wear_ask(me, RVA_NAT_PED_FALLING) != 1
        && wear_ask(me, RVA_NAT_CHUTE_FALL) != 1 && wear_ask(me, RVA_NAT_PED_SWIMMING) != 1 && wear_ask(me, RVA_NAT_PED_RAGDOLL) != 1;
    sig = wear_sig(ped);
    if (calm && sig != 0 && sig == g_wear_sig) { if (g_wear_quiet < 100000) g_wear_quiet++; }
    else { g_wear_quiet = 0; g_wear_moved = GetTickCount64(); }
    if (sig != g_wear_sig && g_wear_on != 0) g_wear_peek = WEAR_PEEK;          /* 0.58.7: your clothes changed: are the straps still on? */
    g_wear_sig = sig;
    if (g_wear_since < 100000) g_wear_since++;

    /* The straps went on and your look has not finished loading since: off with them. */
    if (g_wear_on != 0 && ready == 0 && g_wear_since < 180) {
        if (++g_wear_unready >= 24) {
            logf_("straps %08x: your look has not finished loading for 8 s since they went on: taken off, and left off until the game is started again", g_wear_on);
            wear_remove(ped, g_wear_on);
            g_wear_on = 0; g_wear_stage = 0; g_wear_unready = 0; g_wear_off_session = 1;
            return;
        }
    } else g_wear_unready = 0;

    /* Straps a character you switched away from still wears, with no bag on now. */
    if (g_wear_on == 0 && want == 0 && g_wear_last != 0 && g_wear_stage == 0) {
        if (!calm || g_wear_quiet < WEAR_QUIET_FIRST) return;
        if (g_dress_told == 1 || wear_worn(ped, g_wear_last) == 1) {      /* (through a gate: that mod may hold them under a record of its own) */
            wear_remove(ped, g_wear_last);
            logf_("straps %08x: still on this character from before: taken off", g_wear_last);
        }
        g_wear_last = 0;
        return;
    }

    if (g_wear_on != 0 && g_wear_on != want && g_wear_stage == 0) {
        if (!calm && ++g_wear_hold < 90) return;            /* not in the air, not mid-load: half a minute at most */
        g_wear_hold = 0;
        if (g_dress_told == 1 || wear_worn(ped, g_wear_on) == 1) {
            wear_remove(ped, g_wear_on);
            logf_("straps %08x: taken off", g_wear_on);
        } else logf_("straps %08x: no longer on you: nothing to take off", g_wear_on);
        g_wear_on = 0;
        g_wear_last = 0;
    }
    if (want == 0) { g_wear_stage = 0; return; }
    if (g_wear_stage == 0) {
        if (g_wear_on == want) {
            if (g_wear_peek > 0) g_wear_peek--;            /* 0.58.7: right after a change of clothes: at every step */
            else if (++g_wear_look % 30 != 0) return;      /* every ten seconds or so: still on? */
            w = wear_worn(ped, want);
            if (w != 0) {
                if (w == 1 && g_wear_since > 2 * WEAR_SOON) { g_wear_undone = 0; g_wear_drops = 0; g_wear_changes = 0; }    /* they stay on */
                return;
            }
            if (g_wear_since > 2 * WEAR_SOON) { g_wear_undone = 0; g_wear_drops = 0; g_wear_changes = 0; }
            rest = wear_rest(ped, want);                   /* 0.58.8: other clothes than when they went on? */
            changed = rest != 0 && g_wear_base != 0 && rest != g_wear_base;
            if (changed && ++g_wear_changes > WEAR_CHANGE_MAX) changed = false;
            back = changed || g_wear_since >= WEAR_SOON;   /* a change of clothes, or on for a while (0.58.7): not a fight */
            g_wear_on = 0;
            g_wear_peek = 0;
            g_wear_counted = 0;
            if (!changed) {
                g_wear_drops++; g_wear_counted = 1;
                if (g_wear_since < WEAR_UNDONE) { g_wear_undone++; g_wear_counted = 3; }
            }
            g_wear_quiet = 0;
            g_wear_moved = g_wear_gone = GetTickCount64();
            g_wear_need = back ? WEAR_QUIET_BACK : WEAR_QUIET_AGAIN;
            if (g_wear_undone >= 3) {
                g_wear_off_session = 1;
                logf_("straps %08x: taken off you three times running right after they went on: something else dresses you (another mod's character?). "
                      "Left off until the game is started again, so nothing fights over your clothes", want);
            } else if (g_wear_drops > WEAR_AGAIN_MAX) {
                logf_("straps %08x: the game took them off you %d times with this bag on: left off until the bag comes off", want, g_wear_drops);
            } else if (changed) {
                logf_("straps %08x: the game took them off you with a change of your clothes (not counted, %d such in a row): on again in a moment (0.58.8)",
                      want, g_wear_changes);
            } else if (back) {
                logf_("straps %08x: the game took them off you after a while (%d of %d): on again in a moment (0.58.7)",
                      want, g_wear_drops, WEAR_AGAIN_MAX);
            } else {
                logf_("straps %08x: the game took them off you (%d of %d): on again once your look has been left alone for ten seconds",
                      want, g_wear_drops, WEAR_AGAIN_MAX);
            }
            return;
        }
        if (g_wear_tries >= 6 || g_wear_drops > WEAR_AGAIN_MAX) return;
        if (!calm || g_wear_quiet < WEAR_QUIET_BACK) return;
        if (g_wear_need == WEAR_QUIET_AGAIN && g_wear_quiet < WEAR_QUIET_AGAIN) {
            /* 0.58.8: the ten seconds are running. A look that has been still for the short wait and
             * is not the one the straps went on with: it was a change of clothes after all. */
            if (GetTickCount64() - g_wear_moved < WEAR_BACK_MS || g_wear_changes >= WEAR_CHANGE_MAX) return;
            rest = wear_rest(ped, want);
            if (rest == 0 || g_wear_base == 0 || rest == g_wear_base) return;
            g_wear_changes++;
            if ((g_wear_counted & 1) && g_wear_drops > 0) g_wear_drops--;
            if ((g_wear_counted & 2) && g_wear_undone > 0) g_wear_undone--;
            g_wear_counted = 0;
            g_wear_need = WEAR_QUIET_BACK;
            if (g_wear_off_session || g_wear_drops > WEAR_AGAIN_MAX) return;
            logf_("straps %08x: your clothes are not the ones they went on with: a change of clothes, on again now (0.58.8)", want);
        }
        if (g_wear_quiet < g_wear_need) return;
        if (g_wear_need == WEAR_QUIET_BACK && GetTickCount64() - g_wear_moved < WEAR_BACK_MS) return;     /* 0.58.7 */
        w = wear_worn(ped, want);
        if (w == 1) {                                       /* a character you switched back to */
            g_wear_on = want; g_wear_ped = ped; g_wear_last = want; g_wear_look = 1;
            g_wear_base = wear_rest(ped, want); g_wear_gone = 0;
            if (!g_wear_told) { g_wear_told = 1; logf_("straps %08x: already on you", want); }
            return;
        }
        if (w == 2) return;
        if (!wear_handle(ped, want, g_wear_h)) {
            logf_("straps %08x: the game has no such item for your ped (%s)", want, male ? "a man" : "a woman");
            g_wear_tries = 6;
            return;
        }
        g_wear_item = want;
        g_wear_stage = 1;
        g_wear_wait = 0;
        return;
    }
    if (g_wear_item != want) { g_wear_stage = 0; return; }
    if (g_wear_stage == 1) {
        w = wear_loaded(g_wear_h, g_wear_wait % 10 == 0);
        if (w < 0) { g_wear_stage = 0; g_wear_tries = 6; return; }
        if (w == 0) {
            if (++g_wear_wait > 200) { logf_("straps %08x: not loaded after half a minute", want); g_wear_stage = 0; g_wear_tries++; }
            return;
        }
        if (!calm || g_wear_quiet < 3) return;              /* loaded: a still moment first */
        g_wear_base = wear_rest(ped, want);                 /* 0.58.8: the look they go on with */
        w = wear_apply(ped, true);
        logf_("straps %08x: loaded, put on you (%s, queued): the game said %d", want, male ? "a man's" : "a woman's", w);
        if (g_wear_gone != 0) {
            logf_("straps %08x: that is %u ms after they were missed", want, (unsigned)(GetTickCount64() - g_wear_gone));
            g_wear_gone = 0;
        }
        g_wear_tries++;
        g_wear_since = 0;
        if (w < 0) { g_wear_stage = 0; g_wear_tries = 6; return; }
        g_wear_on = want;
        g_wear_ped = ped;
        g_wear_last = want;
        g_wear_stage = 2;
        g_wear_wait = 0;
        return;
    }
    if (++g_wear_wait < 12) return;                         /* about three seconds */
    w = wear_worn(ped, want);
    if (w == 2 && g_wear_wait < 60) return;
    logf_("straps %08x: %s", want, w == 1 ? "on you" : w == 2 ? "still coming after 14 s" : "not seen on you");
    if (w == 1) g_wear_tries = 0;
    else if (w == 0) { g_wear_on = 0; g_wear_quiet = 0; g_wear_need = WEAR_QUIET_AGAIN; g_wear_counted = 0; }
    g_wear_stage = 0;
    g_wear_look = 1;
}

static void prompt_make(void) {
    ULONGLONG now = GetTickCount64();
    uint64_t number = 0, valid = 0, refused = 0, obj = 0;
    const char *why = "";
    bool text = false;
    int i;
    if (now < g_prompt_retry) return;
    g_prompt_retry = now + 1000;
    if (g_prompt_makes >= PROMPT_MAKES_MAX) { prompt_off("the game keeps dropping the prompt"); return; }
    if (!prompt_begin(&number, &why)) {
        if (strstr(why, "faulted") != NULL) { prompt_off(why); return; }
        /* Not for good: the scripts that run change. After eight misses it is tried every five seconds. */
        if (++g_prompt_misses >= 8) {
            g_prompt_retry = now + 5000;
            if (g_prompt_misses == 8) logf_("sale: %s; no prompt for now (tried again every few seconds), the pad's Triangle / Y sells while locked on", why);
        }
        return;
    }
    g_prompt_misses = 0;
    g_prompt = (int32_t)number;
    g_prompt_makes++;
    if (!prompt_call(RVA_NAT_PROMPT_VALID, (uint32_t)g_prompt, 0, 0, &valid)) { prompt_off("checking the prompt faulted"); return; }
    if (!(valid & 0xff)) {
        if (++g_prompt_misses >= 8) prompt_off("the game made no prompt");
        return;
    }
    __try { obj = ((FnPromptObject)(g_base + RVA_FN_PROMPT_OBJECT))(g_prompt); }
    __except (EXCEPTION_EXECUTE_HANDLER) { obj = 0; }
    if (obj > 0x10000) text = prompt_text(obj);
    if (!prompt_call(RVA_NAT_PROMPT_CONTROL, (uint32_t)g_prompt, g_pset.control, 0, &refused)) { prompt_off("setting the prompt's button faulted"); return; }
    for (i = 0; i < 62; i++) {
        if (!((g_pset.attributes >> i) & 1)) continue;
        if (!prompt_call(RVA_NAT_PROMPT_ATTRIBUTE, (uint32_t)g_prompt, (uint64_t)i, 1, NULL)) { prompt_off("setting up the prompt faulted"); return; }
    }
    if (g_pset.mode >= 0 && !prompt_call(RVA_NAT_PROMPT_STANDARD, (uint32_t)g_prompt, (uint64_t)g_pset.mode, 0, NULL)) { prompt_off("setting up the prompt faulted"); return; }
    if (g_pset.type >= 0 && !prompt_call(RVA_NAT_PROMPT_TYPE, (uint32_t)g_prompt, (uint64_t)g_pset.type, 0, NULL)) { prompt_off("setting the prompt's type faulted"); return; }
    if (g_pset.priority >= 0 && !prompt_call(RVA_NAT_PROMPT_PRIORITY, (uint32_t)g_prompt, (uint64_t)g_pset.priority, 0, NULL)) { prompt_off("setting the prompt's priority faulted"); return; }
    if (g_pset.entity && prompt_slot()->handle[0] != 0
        && !prompt_call(RVA_NAT_PROMPT_ENTITY, (uint32_t)g_prompt, prompt_slot()->handle[0], prompt_slot()->handle[1], NULL)) { prompt_off("tying the prompt to the customer faulted"); return; }
    /* Hidden until you lock on. */
    if (!prompt_call(RVA_NAT_PROMPT_VISIBLE, (uint32_t)g_prompt, 0, 0, NULL)
        || !prompt_call(RVA_NAT_PROMPT_ENABLED, (uint32_t)g_prompt, 0, 0, NULL)
        || !prompt_call(RVA_NAT_PROMPT_END, (uint32_t)g_prompt, 0, 0, NULL)) { prompt_off("registering the prompt faulted"); return; }
    g_prompt_state = 1;
    g_prompt_shown = false;
    g_prompt_serial = g_pset.serial;
    g_reason = -2;
    logf_("sale: prompt %d made: text \"%s\" %s, button %08x %s, mode %d, attributes %llx, type %d, priority %d, tied to the customer %d",
          g_prompt, prompt_words(), text ? "written" : "NOT written (it will be blank)", g_pset.control,
          (uint32_t)refused == 4 ? "REFUSED (the game knows no such control: the prompt has no button)" : "set",
          g_pset.mode, (unsigned long long)g_pset.attributes, g_pset.type, g_pset.priority, g_pset.entity);
}

/* The prompt is there while you are locked on, and only then. */
static void prompt_step(bool show) {
    uint64_t valid = 0;
    if (g_prompt_state < 0) return;
    if (g_prompt_state == 1 && g_prompt_serial != g_pset.serial) {
        prompt_call(RVA_NAT_PROMPT_DELETE, (uint32_t)g_prompt, 0, 0, NULL);
        g_prompt_state = 0;
        g_prompt_retry = 0;
    }
    if (g_prompt_state == 1) {
        if (!prompt_call(RVA_NAT_PROMPT_VALID, (uint32_t)g_prompt, 0, 0, &valid)) { prompt_off("checking the prompt faulted"); return; }
        if (!(valid & 0xff)) g_prompt_state = 0;       /* its script ended and took it along */
    }
    if (g_prompt_state == 0) {
        if (!show) return;
        prompt_make();
        if (g_prompt_state != 1) return;
    }
    if (show == g_prompt_shown && g_tick % 43 != 0) return;
    if (!prompt_call(RVA_NAT_PROMPT_VISIBLE, (uint32_t)g_prompt, show, 0, NULL)
        || !prompt_call(RVA_NAT_PROMPT_ENABLED, (uint32_t)g_prompt, show, 0, NULL)) { prompt_off("showing the prompt faulted"); return; }
    g_prompt_shown = show;
}

/* Says, when it changes, whether the game shows the prompt, and if not, why not. */
static void prompt_state(void) {
    uint64_t obj = 0;
    uint32_t reason = 0;
    const char *what = "";
    if (g_prompt_state != 1 || g_reason_said >= 24) return;
    __try { obj = ((FnPromptObject)(g_base + RVA_FN_PROMPT_OBJECT))(g_prompt); }
    __except (EXCEPTION_EXECUTE_HANDLER) { obj = 0; }
    if (obj <= 0x10000 || !rd(obj + OFF_PROMPT_REASON, &reason, sizeof reason)) return;
    if ((int)reason == g_reason) return;
    g_reason = (int)reason;
    g_reason_said++;
    switch (reason) {
    case 0:  what = "the game shows it"; break;
    case 1:  what = "not registered"; break;
    case 2:  what = "waiting to be registered"; break;
    case 9: case 10: what = "it failed the game's prompt filter"; break;
    case 12: what = "inputs are switched off"; break;
    case 16: case 38: what = "out of range"; break;
    case 19: what = "switched off (it is hidden until you lock on)"; break;
    case 33: what = "waiting for its picture"; break;
    case 34: what = "not in the group of prompts that is showing"; break;
    case 39: what = "its control is switched off"; break;
    default: what = "see eUIPromptDisableReason"; break;
    }
    logf_("sale: prompt state %u: %s (locked on: %d)", reason, what, g_locked ? 1 : 0);
}

/* Is the ped you are locked on to, or aiming at, this one? 1 yes, 0 no, -1 it faulted. */
static int locked_on(const Slot *s) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t target[2] = { 0, 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint64_t ent = 0;
    args[0] = 0;                        /* the player: there is only you */
    args[1] = (uint64_t)target;
    args[2] = 0;
    args[3] = 1;
    if (!native_run(RVA_NAT_INTERACTION_TARGET, args, ret)) return -1;
    if ((ret[0] & 0xff) && target[0] != 0) {
        if (target[0] == s->handle[0] && target[1] == s->handle[1]) return 1;
        if (!call_entity(target, &ent)) return -1;
        if (ent == s->ent) return 1;
    }
    memset(args, 0, sizeof args);
    memset(ret, 0, sizeof ret);
    args[1] = s->handle[0];
    args[2] = s->handle[1];
    if (!native_run(RVA_NAT_TARGETTING_ENTITY, args, ret)) return -1;
    return (ret[0] & 0xff) ? 1 : 0;
}

/* 0.19.0: which man of your corner crews are you locked on to, or aiming at? His number from
 * 0, -1 nobody, -2 it faulted. */
static int corner_locked(void) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t target[2] = { 0, 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint64_t ent = 0;
    int i;
    args[1] = (uint64_t)target;
    args[3] = 1;
    if (!native_run(RVA_NAT_INTERACTION_TARGET, args, ret)) return -2;
    if ((ret[0] & 0xff) && target[0] != 0) {
        if (!call_entity(target, &ent)) return -2;
        for (i = 0; i < MAX_CORNER; i++) {
            const Slot *s = g_corner[i];
            if (!slot_alive(s)) continue;
            if ((target[0] == s->handle[0] && target[1] == s->handle[1]) || ent == s->ent) return i;
        }
    }
    for (i = 0; i < MAX_CORNER; i++) {
        const Slot *s = g_corner[i];
        if (!slot_alive(s)) continue;
        memset(args, 0, sizeof args);
        memset(ret, 0, sizeof ret);
        args[1] = s->handle[0];
        args[2] = s->handle[1];
        if (!native_run(RVA_NAT_TARGETTING_ENTITY, args, ret)) return -2;
        if (ret[0] & 0xff) return i;
    }
    return -1;
}

/* 0.47.0: which of your workers are you locked on to, or aiming at? His slot from 0, -1 nobody,
 * -2 it faulted (as corner_locked). */
static int work_locked(void) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t target[2] = { 0, 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint64_t ent = 0;
    int i;
    args[1] = (uint64_t)target;
    args[3] = 1;
    if (!native_run(RVA_NAT_INTERACTION_TARGET, args, ret)) return -2;
    if ((ret[0] & 0xff) && target[0] != 0) {
        if (!call_entity(target, &ent)) return -2;
        for (i = 0; i < MAX_WORK; i++) {
            const Slot *s = g_work[i];
            if (!slot_alive(s)) continue;
            if ((target[0] == s->handle[0] && target[1] == s->handle[1]) || ent == s->ent) return i;
        }
    }
    for (i = 0; i < MAX_WORK; i++) {
        const Slot *s = g_work[i];
        if (!slot_alive(s)) continue;
        memset(args, 0, sizeof args);
        memset(ret, 0, sizeof ret);
        args[1] = s->handle[0];
        args[2] = s->handle[1];
        if (!native_run(RVA_NAT_TARGETTING_ENTITY, args, ret)) return -2;
        if (ret[0] & 0xff) return i;
    }
    return -1;
}

/* 0.56.0: which of a gang's men are you locked on to? -1 none, -2 it faulted. */
static int rival_locked(void) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t target[2] = { 0, 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    uint64_t ent = 0;
    int i;
    args[1] = (uint64_t)target;
    args[3] = 1;
    if (!native_run(RVA_NAT_INTERACTION_TARGET, args, ret)) return -2;
    if ((ret[0] & 0xff) && target[0] != 0) {
        if (!call_entity(target, &ent)) return -2;
        for (i = 0; i < MAX_RIVAL; i++) {
            const Slot *s = g_rival[i];
            if (!slot_alive(s) || s->body_fight) continue;
            if ((target[0] == s->handle[0] && target[1] == s->handle[1]) || ent == s->ent) return i;
        }
    }
    return -1;
}

/* Once a tick. */
static void sale_step(void) {
    ULONGLONG now;
    uint64_t pressed = 0;
    bool y, by_prompt = false, cust, plug, hire = false, work = false, gang = false;
    int k;
    int locked = 0, target = g_target;
    if (g_state != 1 || g_sale_state < 0) return;
    now = GetTickCount64();
    if (g_sale_until != 0 && now >= g_sale_until) g_sale_until = 0;
    if (g_deal_until != 0 && now >= g_deal_until) g_deal_until = 0;
    /* Who can be locked on to right now: the customer of the order, the Plug you stand with. */
    cust = g_sale_until != 0 && g_cust.ent != 0 && g_cust.handle[0] != 0 && g_cust.wait == 0 && ped_live(g_cust.ent, g_cust.ent_id);
    plug = g_deal_until != 0 && g_deal_slot->ent != 0 && g_deal_slot->handle[0] != 0 && g_deal_slot->wait == 0
        && ped_live(g_deal_slot->ent, g_deal_slot->ent_id);
    {   /* 0.42.0: from the Plug to the Cook or back: the prompt is made again, with the other one's words */
        static const Slot *was;
        if (was != g_deal_slot) { was = g_deal_slot; if (g_target == 1) g_pset.serial++; }
    }
    if (g_hire_until != 0 && now >= g_hire_until) g_hire_until = 0;
    for (k = 0; k < MAX_CORNER && g_hire_until != 0 && !g_hire_off; k++) if (slot_alive(g_corner[k])) hire = true;
    if (g_work_until != 0 && now >= g_work_until) g_work_until = 0;
    for (k = 0; k < MAX_WORK && g_work_until != 0; k++) if (slot_alive(g_work[k])) work = true;
    if (g_gang_until != 0 && now >= g_gang_until) g_gang_until = 0;
    gang = g_gang_until != 0 && !g_gang_off && !g_rival_hot && !g_scuffle && !g_press_held && x_on(X_RIVAL);      /* 0.56.0 */
    if (!cust && !plug && !hire && !work && !gang) {
        if (g_prompt_shown) prompt_step(false);
        g_locked = false;
        g_was_y = false;
        return;
    }
    if (cust) { locked = locked_on(&g_cust); target = 0; }
    if (locked == 0 && plug) {
        locked = locked_on(g_deal_slot);
        if (locked == 1 || !cust) target = 1;
    }
    if (locked < 0) { sale_off("asking the game what you are locked on to faulted"); return; }
    if (locked == 0 && hire) {          /* 0.19.0: a man of your corner crew */
        k = corner_locked();
        if (k == -2) { g_hire_off = true; logf_("hire: asking the game what you are locked on to faulted; no hiring by locking on this session"); }
        else if (k >= 0) {
            locked = 1;
            target = 2;
            if (k != g_hire_slot) { g_hire_slot = k; if (g_target == 2) g_pset.serial++; }
        }
    }
    if (locked == 0 && work) {          /* 0.47.0: one of your workers */
        k = work_locked();
        if (k == -2) { g_work_until = 0; logf_("work: asking the game what you are locked on to faulted"); }
        else if (k >= 0) {
            locked = 1;
            target = 3;
            if (k != g_work_slot) { g_work_slot = k; if (g_target == 3) g_pset.serial++; }
        }
    }
    if (locked == 0 && gang) {          /* 0.56.0: one of a gang's men, at peace */
        static int boss_was;
        if (boss_was != g_gang_boss) { boss_was = g_gang_boss; if (g_target == 4) g_pset.serial++; }
        k = rival_locked();
        if (k == -2) { g_gang_off = true; logf_("gang: asking the game what you are locked on to faulted; no asking for the boss this session"); }
        else if (k >= 0) {
            locked = 1;
            target = 4;
            if (k != g_gang_slot) { g_gang_slot = k; if (g_target == 4) g_pset.serial++; }
        }
    }
    if (target != g_target) {
        g_target = target;
        g_pset.serial++;             /* the prompt is made again, with the other one's text */
    }
    if ((locked == 1) != g_locked) {
        g_locked = locked == 1;
        if (g_locked && g_lock_said < 8) { g_lock_said++; logf_("sale: locked on to %s", prompt_who()); }
    }
    prompt_step(g_locked);
    prompt_state();
    pad_read();
    y = ((g_pad_bits >> (VK_PAD_Y - VK_PAD_FIRST)) & 1) != 0;
    if (g_locked && now >= g_sale_quiet) {
        if (g_prompt_state == 1 && g_prompt_shown
            && prompt_call(RVA_NAT_PROMPT_PRESSED, (uint32_t)g_prompt, 0, 0, &pressed) && (pressed & 0xff)) by_prompt = true;
        if (by_prompt || (y && !g_was_y)) {
            if (g_target == 4) {
                if (g_gang_slot >= 0 && g_gang_slot < MAX_RIVAL) {
                    Slot *him = g_rival[g_gang_slot];
                    bool boss = g_gang_boss != 0 && g_gang_slot == g_gang_boss - 1;
                    g_gang_fired[boss ? 2 : ((g_gang_asked >> g_gang_slot) & 1) ? 1 : 0] = now;
                    g_gang_asked |= 1ull << g_gang_slot;
                    /* he answers with a nod or a wave-off (the men who stand with a clip) */
                    if (him->act > 0 && him->busy_until == 0 && x_on(X_ANIM) && anim_loaded(g_gest[boss ? 1 : 2][0])
                        && anim_play(him, g_gest[boss ? 1 : 2], false)) { him->act_state = 2; him->act_next = 4; }
                }
            }
            else if (g_target == 3) { if (g_work_slot >= 0 && g_work_slot < MAX_WORK) g_work_fired[g_work_slot] = now; }
            else if (g_target == 2) g_hire_fired = now;
            else if (g_target) { if (g_deal_slot == &g_cookman) g_cook_fired = now; else g_deal_fired = now; }
            else g_sale_fired = now;
            g_sale_quiet = now + 1500;
            logf_("sale: locked on to %s and pressed (%s)", prompt_who(), by_prompt ? "the prompt" : "the pad");
        }
    }
    g_was_y = y;
}

static bool pad_put(void **slot, void *fn) {
    __try { InterlockedExchangePointer(slot, fn); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}

/* Where vise-luau.asi keeps GetAsyncKeyState, as an rva; 0 = not found. Its code reads
 *   lea rdx, "GetAsyncKeyState" / mov rcx, module / call GetProcAddress / ... / mov [place], rax
 * and the first such store after the name is the place. */
static uint64_t pad_slot_find(const uint8_t *image) {
    uint64_t found = 0;
    __try {
        const IMAGE_DOS_HEADER *dos = (const IMAGE_DOS_HEADER *)image;
        const IMAGE_NT_HEADERS64 *nt;
        const IMAGE_SECTION_HEADER *sec;
        static const char name[] = "GetAsyncKeyState";
        uint32_t size, i, s, at = 0;
        if (dos->e_magic != IMAGE_DOS_SIGNATURE) return 0;
        nt = (const IMAGE_NT_HEADERS64 *)(image + dos->e_lfanew);
        if (nt->Signature != IMAGE_NT_SIGNATURE) return 0;
        size = nt->OptionalHeader.SizeOfImage;
        sec = IMAGE_FIRST_SECTION(nt);
        for (s = 0; s < nt->FileHeader.NumberOfSections && !found; s++) {
            uint32_t from = sec[s].VirtualAddress, len = sec[s].Misc.VirtualSize;
            if (!(sec[s].Characteristics & IMAGE_SCN_MEM_EXECUTE) || from + len > size || len < 64) continue;
            for (i = from; i + 40 < from + len && !found; i++) {
                int32_t disp;
                uint32_t target, j;
                if (image[i] != 0x48 || image[i + 1] != 0x8d || image[i + 2] != 0x15) continue;    /* lea rdx, [rip + ..] */
                memcpy(&disp, image + i + 3, 4);
                target = i + 7 + (uint32_t)disp;
                if (target >= size - sizeof name || memcmp(image + target, name, sizeof name) != 0) continue;
                at = i + 7;
                for (j = at; j < at + 24; j++) {
                    if (image[j] != 0x48 || image[j + 1] != 0x89 || image[j + 2] != 0x05) continue;  /* mov [rip + ..], rax */
                    memcpy(&disp, image + j + 3, 4);
                    target = j + 7 + (uint32_t)disp;
                    if (target < size - 8 && (target & 7) == 0) found = target;
                    break;
                }
            }
        }
    } __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
    return found;
}

static void pad_step(void) {
    HMODULE luau, user, xinput;
    uint64_t slot, now, rva;
    FARPROC real;
    if (++g_pad_tick % 30) return;
    if (g_pad_hook == 1) ds_report();
    if (g_pad_hook != 0) return;
    luau = GetModuleHandleW(L"vise-luau.asi");
    user = GetModuleHandleW(L"user32.dll");
    if (!luau || !user) return;
    real = GetProcAddress(user, "GetAsyncKeyState");
    if (!real) return;
    if (g_pad_rva == 0) g_pad_rva = pad_slot_find((const uint8_t *)luau);
    rva = g_pad_rva;
    slot = rva ? (uint64_t)luau + rva : 0;
    now = slot ? rd64(slot) : 0;
    if (now != (uint64_t)real) {
        /* Not found by its code, or not filled yet: the two places it has been in. */
        uint64_t a = rd64((uint64_t)luau + RVA_LUAU_KEYSTATE), b = rd64((uint64_t)luau + RVA_LUAU_KEYSTATE2);
        if (a == (uint64_t)real) { slot = (uint64_t)luau + RVA_LUAU_KEYSTATE; now = a; }
        else if (b == (uint64_t)real) { slot = (uint64_t)luau + RVA_LUAU_KEYSTATE2; now = b; }
    }
    if (now == 0 && slot != 0) return;                   /* no script has asked for a key yet */
    if (now != (uint64_t)real) {
        if (++g_pad_misses < 40) return;                 /* twenty seconds of looking, then given up */
        g_pad_hook = -1;
        logf_("pad: vise-luau.asi is not a build this knows (its key routine was not found); scripts get no controller and no answers from this plugin");
        return;
    }
    logf_("pad: vise-luau.asi keeps its key routine at +0x%llx", (unsigned long long)(slot - (uint64_t)luau));
    xinput = GetModuleHandleW(L"xinput1_4.dll");
    if (!xinput) xinput = LoadLibraryW(L"xinput1_4.dll");
    g_pad_get = xinput ? (FnPadGet)GetProcAddress(xinput, "XInputGetState") : NULL;
    if (!g_pad_get) {
        g_pad_hook = -1;
        logf_("pad: no XInput; scripts get no controller");
        return;
    }
    g_key_real = (FnKeyState)real;
    if (!pad_put((void **)slot, (void *)pad_keystate)) {
        g_pad_hook = -1;
        logf_("pad: could not take the key routine's place; scripts get no controller");
        return;
    }
    g_pad_hook = 1;
    logf_("pad: scripts can read the controller (XInput pads, and a DualSense)");
    {
        /* 0.28.1: the focus check's two routines, kept right after the key routine. */
        FARPROC fg = GetProcAddress(user, "GetForegroundWindow"), wp = GetProcAddress(user, "GetWindowThreadProcessId");
        uint64_t at = 0, k;
        for (k = slot + 8; k <= slot + 0x40 && !at; k += 8)
            if (rd64(k) == (uint64_t)fg && rd64(k + 8) == (uint64_t)wp) at = k + 8;
        g_pid_real = (FnWindowPid)wp;
        g_fg_real = (FnForeground)fg;
        if (at && wp && fg && pad_put((void **)at, (void *)pad_window_pid) && pad_put((void **)(at - 8), (void *)pad_foreground))
            logf_("pad: the controller works with the game in the background too (keyboard keys only with it in front)");
        else
            logf_("pad: vise-luau.asi's window check was not found: the controller works only with the game in front");
    }
    if (InterlockedExchange(&g_ds_started, 1) == 0) {
        HANDLE thread = CreateThread(NULL, 0, ds_thread, NULL, 0, NULL);
        if (thread) CloseHandle(thread);
        else logf_("pad: could not start reading a DualSense");
    }
}

/* ==== 0.12.2: what the game itself says an item is worth ====================================
 * "when you buy off the plug you get less than the equal amount of drugs worth": the Plug's
 * prices were made up, and the game has its own for every item. They sit in its price tables
 * (read from memory only, nothing of the game's is called): for an item, records by kind,
 * each a list of (currency, amount). The kind 30aa1cf3 ("sell_shop_default") with cash is
 * what the game pays for one; 039094f0 is taken to be what a shop charges.
 * Once a session, a while after the start, one line per drug item goes to vise.log:
 *   "worth: Cocaine (e60d02f5): sells for N, costs M", then every record of both tables,
 * so that the Plug's prices in drug_plug.luau can be set from them. */
#define RVA_PRICE_DB        0x0abb9aa8ull
#define OFF_DB_COSTS        0x30
#define OFF_DB_COSTS_MORE   0x48
#define OFF_DB_SELLS        0x60
#define KIND_SELL_DEFAULT   0x30aa1cf3u
#define KIND_SHOP_COST      0x039094f0u
typedef struct { uint32_t hash, pad; uint64_t a, b, records; uint16_t count; uint8_t pad2[6]; } PriceEntry;      /* 0x28 bytes */
typedef struct { uint32_t kind, pad, other, pad1; uint64_t parts; uint16_t n; uint8_t pad2[6]; uint64_t mods; uint16_t nmods; uint8_t pad3[6]; } PriceRecord;   /* 0x30 */
typedef struct { uint32_t what; int32_t amount; } PricePart;
static const struct { uint32_t hash; const char *name; } g_worth_items[] = {
    { 0xbefb879fu, "Weed" }, { 0x2344ad8cu, "Purple Drank" }, { 0xb09043fbu, "Cannabis Vape Oil" }, { 0x849efa14u, "Shrooms" },
    { 0x8f9d8cfau, "Pills" }, { 0x1447376bu, "Acid" }, { 0xed5fee9fu, "Ecstasy" }, { 0xb86e6a13u, "Anabolics" },
    { 0xf7e34c21u, "Molly" }, { 0x446b2ffdu, "Crystal" }, { 0xe60d02f5u, "Cocaine" },
    { 0xa1de5a95u, "Joint" }, { 0x86c4f67du, "Coke Baggie" }, { 0xafe9dbaau, "Acid Baggie" }, { 0x8c703474u, "Stash Bag" },
    /* 0.58.9 (the user: "money gained from selling drugs is paid in marked bills", and it is "a
     * game item"): what the game's five Marked Bills items are worth, to pay sales in them.
     * Only these five lines more in vise.log; nothing else is changed. */
    { 0x0e75d177u, "Marked Bills 1" }, { 0x20b875fcu, "Marked Bills 2" }, { 0x38aa25dfu, "Marked Bills 3" },
    { 0x4d394efdu, "Marked Bills 4" }, { 0xfaef2a6au, "Marked Bills 5" },
};
#define WORTH_ITEMS ((int)(sizeof g_worth_items / sizeof g_worth_items[0]))
static int g_worth_next, g_worth_tries;      /* the next item to write; -1 = done */

/* One table's word on an item: the cash amount of `kind` (-1 = none), and every record as text. */
static int price_read(uint64_t db, int table_off, uint32_t item, uint32_t kind, char *out, size_t size) {
    uint64_t table = rd64(db + table_off);
    uint32_t count = rd32(db + table_off + 8) & 0xffff, i, r, p;
    PriceEntry *all, *e = NULL;
    int cash = -1;
    size_t used = 0;
    out[0] = 0;
    if (table < 0x10000 || count == 0) return -1;
    all = (PriceEntry *)malloc((size_t)count * sizeof *all);
    if (!all) return -1;
    if (rd(table, all, (size_t)count * sizeof *all))
        for (i = 0; i < count; i++) if (all[i].hash == item) { e = &all[i]; break; }
    if (e != NULL && e->records > 0x10000) {
        for (r = 0; r < e->count && r < 24; r++) {
            PriceRecord rec;
            if (!rd(e->records + (uint64_t)r * sizeof rec, &rec, sizeof rec)) break;
            used += (size_t)_snprintf_s(out + used, size - used, _TRUNCATE, " %08x[", rec.kind);
            if (used >= size - 1) break;
            for (p = 0; p < rec.n && p < 8; p++) {
                PricePart part;
                if (rec.parts < 0x10000 || !rd(rec.parts + (uint64_t)p * 8, &part, 8)) break;
                if (rec.kind == kind && part.what == HASH_CASH && cash < 0) cash = part.amount;
                used += (size_t)_snprintf_s(out + used, size - used, _TRUNCATE, "%s%08x=%d", p ? "," : "", part.what, part.amount);
                if (used >= size - 1) break;
            }
            if (used >= size - 1) break;
            used += (size_t)_snprintf_s(out + used, size - used, _TRUNCATE, "]");
        }
    }
    free(all);
    return cash;
}

/* Now and then until every item is written: one item a turn, so no line is lost. */
static void worth_step(void) {
    char sells[900], costs[200], part[241];     /* 0.58.9: sells was 200 and cut the list short */
    size_t at, len;
    uint64_t db;
    int sell, cost;
    if (g_state != 1 || g_worth_next < 0 || g_tick % 20 != 7 || g_tick < 600) return;
    db = rd64(g_base + RVA_PRICE_DB);
    if (db < 0x10000) {
        if (++g_worth_tries > 400) { g_worth_next = -1; logf_("worth: the game's price tables were not found"); }
        return;
    }
    sell = price_read(db, OFF_DB_SELLS, g_worth_items[g_worth_next].hash, KIND_SELL_DEFAULT, sells, sizeof sells);
    cost = price_read(db, OFF_DB_COSTS, g_worth_items[g_worth_next].hash, KIND_SHOP_COST, costs, sizeof costs);
    if (costs[0] == 0) cost = price_read(db, OFF_DB_COSTS_MORE, g_worth_items[g_worth_next].hash, KIND_SHOP_COST, costs, sizeof costs);
    logf_("worth: %s (%08x): sells for %d, costs %d (-1 = the game has no such price)",
          g_worth_items[g_worth_next].name, g_worth_items[g_worth_next].hash, sell, cost);
    /* 0.58.9: the whole list, 240 characters a line (a log line holds 350) */
    len = strlen(sells);
    if (len == 0) logf_("worth: %s, every sell price: none", g_worth_items[g_worth_next].name);
    for (at = 0; at < len; at += 240) {
        strncpy_s(part, sizeof part, sells + at, 240);
        logf_("worth: %s, every sell price%s:%s", g_worth_items[g_worth_next].name, at ? " (more)" : "", part);
    }
    logf_("worth: %s, every cost:%s", g_worth_items[g_worth_next].name, costs[0] ? costs : " none");
    if (++g_worth_next >= WORTH_ITEMS) g_worth_next = -1;
}


/* ==== 0.15.0: a path on the satnav ======================================================
 *   "drug_dealer: ROUT <n> <x> <y> <z> [slot]"   n: 1 the drop-off, 2 the Plug
 *   "drug_dealer: ROUT <n> off"                   (0.15.0 heard "NAVI"; see nav_step for why not now)
 * The game's script command for a route of a script's own on the satnav
 * (PATH::_START_SCRIPTED_GPS_ROUTE) takes a small form: which of the satnav's route slots, a
 * colour, where to. Slot 0 holds the route to your own map waypoint and slot 1 the one of the
 * game's missions, so the mod asks for slot 2 first and neither is touched. The game works the
 * path out a little later by itself; the plugin looks every two seconds and says in the log
 * what came of it (0.15.0 tried four ways in turn every few seconds, which did harm: see
 * nav_step; the plain command in slot 2 is the one that gave a route). The satnav has four
 * slots (0..3) and does not check the number, so no other is ever passed. One route at a time: the one
 * asked for last, and when that goes the other, if it is still wanted. Not seen in the game
 * before 0.15.0 was installed, so it has a guard like the markers' (the first three asks). */
#define RVA_NAT_GPS_START    0x03c17180ull   /* PATH::_START_SCRIPTED_GPS_ROUTE(form) */
#define RVA_NAT_GPS_DEFAULT  0x03c0d550ull   /* PATH::_INIT_SCRIPTED_GPS_ROUTE_PARAMS(form): the game's usual values */
#define RVA_NAT_GPS_STOP     0x03c17590ull   /* PATH::_STOP_ROUTE_IN_GPS_SLOT(slot) */
#define RVA_NAT_GPS_HAS      0x03c0d490ull   /* PATH::_HAS_ROUTE_IN_GPS_SLOT(slot) -> bool */
#define RVA_NAT_GPS_LENGTH   0x03c0c4b0ull   /* PATH::_GET_ROUTE_LENGTH_IN_GPS_SLOT(slot) -> metres */
#define RVA_NAT_GPS_PENDING  0x03c0ee30ull   /* PATH::_IS_PENDING_ROUTE_IN_GPS_SLOT(slot) -> bool: asked for, not worked out yet */
#define RVA_NAT_GPS_SHOW     0x03c15d80ull   /* PATH::_SET_ROUTE_IN_GPS_SLOT_ENABLED(slot, on): drawn or not */
#define NAV_TYPE_PLACE       0x97ead593b2ef6f44ull   /* the kind of "where to" that is an entity or, with none, a place */
#define NAV_COLOUR           0x0490deb3u             /* "color_objective", what the game's own routes use */
#define NAVS 4            /* 0.42.0: 3 the Cook; 0.56.0: 4 a gang's leader */
#define NAV_WAYS 4          /* slot 2 plain, slot 2 under a script, slot 1 plain, slot 1 under a script */
typedef struct { bool on; float pos[3]; int slot; } Nav;
typedef struct { uint64_t a, b, hash; } NavType;   /* of an object's kind the command reads the hash only */
static Nav g_navs[NAVS];
static int g_nav_want = -1;      /* which of them the satnav should lead to */
static int g_nav_live = -1;      /* which of them was asked of the game, and in which slot */
static int g_nav_slot, g_nav_way, g_nav_wait, g_nav_asks, g_nav_said, g_nav_age;
static bool g_nav_found, g_nav_dirty;
static const NavType g_nav_kind_place = { 0, 0, NAV_TYPE_PLACE }, g_nav_kind_form = { 0, 0, 0 };
/* "Where to": the kind, then the place on a 16-byte line (the game reads it as one), no entity. */
__declspec(align(16)) static struct { uint64_t pad; const NavType *kind; float place[4]; uint64_t entity[2]; uint64_t spare[2]; } g_nav_to;
__declspec(align(16)) static uint8_t g_nav_form[0x80];

/* 0.32.0 ("make it so the waypoints dont glitch and stay forever"): the game ties a map marker to
 * the game script that was running when it was made, and MAP::REMOVE_BLIP only takes it off
 * under that same script. VISE runs the scripts' calls under whichever game script is running,
 * so a marker made under one could not be taken off under another: it stayed for good (and went
 * by itself, a "glitch", when its script ended). "UNBL <id>" from a script whose removal was
 * refused: the game's own routine that asks every script for that marker takes it off. */
#define RVA_FN_REMOVE_SCRIPT_RES 0x00bd3130ull   /* (type, id): every script's handler is asked */
#define RVA_NAT_BLIP_EXISTS      0x044bdb20ull   /* MAP::DOES_BLIP_EXIST(blip) -> bool */
typedef void (*FnRemoveRes)(uint32_t type, int32_t id);
static int g_unbl_said;
static bool blip_there(int32_t id) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    __declspec(align(16)) uint64_t ret[4] = { 0 };
    args[0] = (uint64_t)(uint32_t)id;
    return native_run(RVA_NAT_BLIP_EXISTS, args, ret) && (ret[0] & 0xff) != 0;
}
static void handle_unbl(const char *m) {
    int id = 0;
    bool before, after;
    if (g_state != 1 || sscanf_s(m, "%d", &id) != 1 || id <= 0) return;
    before = blip_there(id);
    if (before) {
        __try { ((FnRemoveRes)(g_base + RVA_FN_REMOVE_SCRIPT_RES))(0x10, id); }
        __except (EXCEPTION_EXECUTE_HANDLER) { logf_("markers: taking marker %d off faulted", id); return; }
    }
    after = before && blip_there(id);
    if (g_unbl_said++ < 40) logf_("markers: marker %d %s", id, !before ? "was already gone" : after ? "is STILL there" : "taken off");
}

/* 0.43.0 ("give the cook a lab icon"): the names of the game's map icons are not in its files,
 * only their hashes, in its icon table (pointer at image + 0x999A9C8, u16 count at + 0x999A9D0,
 * 16-byte entries with the lower-case joaat of the name first). "ICON <marker id> lab" from a
 * script: the plugin tries names a lab icon may have, in the order below, and gives the marker
 * the first one the game has (MAP::SET_BLIP_SPRITE); every one it has is written in the log. */
#define RVA_ICON_TABLE           0x0999a9c8ull
#define RVA_NAT_BLIP_SPRITE      0x044c29c0ull   /* MAP::SET_BLIP_SPRITE(blip, icon hash, true) */
static uint32_t name_hash(const char *a, const char *b) {
    uint32_t h = 0;
    const char *t;
    for (t = a; *t; t++) { h += (uint8_t)*t; h += h << 10; h ^= h >> 6; }
    for (t = b; *t; t++) { h += (uint8_t)*t; h += h << 10; h ^= h >> 6; }
    h += h << 3; h ^= h >> 11; h += h << 15;
    return h;
}
static const char *const ICON_WORDS[] = { "meth_lab", "drug_lab", "drugs_lab", "lab", "labs", "laboratory",
    "chem_lab", "chemistry_lab", "cook_lab", "lab_meth", "lab_drugs", "lab_drug", "chemistry", "chemical",
    "chemicals", "chemist", "flask", "beaker", "test_tube", "science", "scientist", "synthetics_lab",
    "synthetics", "meth", "meth_cook", "cook", "drug_cook", "drug_factory", "drug_production", "factory",
    "production", "cocaine_lab", "coke_lab", "acid_lab", "weed_lab", "grow_op", "weed_farm", "pharmacy", NULL };
static const char *const ICON_PREFIXES[] = { "blip_", "blip_ambient_", "blip_location_", "blip_mission_",
    "blip_property_", "blip_business_", "blip_biz_", "blip_shop_", "blip_activity_", "blip_drug_", "blip_drugs_", NULL };
static void handle_icon(const char *m) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    uint64_t table = 0, at;
    uint16_t count = 0;
    uint32_t *seen = NULL, best = 0;
    char found[400], name[64];
    const char *best_name = NULL;
    int id = 0, w, p, k, n_found = 0;
    size_t used = 0;
    static int said;
    found[0] = 0;
    if (g_state != 1 || sscanf_s(m, "%d", &id) != 1 || id <= 0) return;
    if (!rd(g_base + RVA_ICON_TABLE, &table, 8) || !rd(g_base + RVA_ICON_TABLE + 8, &count, 2) || table < 0x10000 || count == 0 || count > 8000) {
        logf_("markers: the game's icon table could not be read: marker %d keeps its icon", id);
        return;
    }
    seen = (uint32_t *)malloc((size_t)count * 4);
    if (!seen) return;
    for (k = 0; k < count; k++) {
        at = table + (uint64_t)k * 16;
        if (!rd(at, &seen[k], 4)) seen[k] = 0;
    }
    for (w = 0; ICON_WORDS[w]; w++) {
        for (p = 0; ICON_PREFIXES[p]; p++) {
            uint32_t h = name_hash(ICON_PREFIXES[p], ICON_WORDS[w]);
            for (k = 0; k < count; k++) {
                if (seen[k] != h) continue;
                _snprintf_s(name, sizeof name, _TRUNCATE, "%s%s", ICON_PREFIXES[p], ICON_WORDS[w]);
                if (!best_name) { best = h; best_name = ICON_WORDS[w]; logf_("markers: icon %s is the game's (%08x)", name, h); }
                if (used + strlen(name) + 2 < sizeof found) { used += (size_t)_snprintf_s(found + used, sizeof found - used, _TRUNCATE, "%s%s", n_found ? " " : "", name); }
                n_found++;
                break;
            }
        }
    }
    free(seen);
    if (said++ < 4) logf_("markers: %d icons in the game; %d of the lab names tried are among them: %s", (int)count, n_found, n_found ? found : "none");
    if (!best_name) { logf_("markers: no lab icon found: marker %d keeps its icon", id); return; }
    if (!blip_there(id)) { logf_("markers: marker %d is gone: no icon given", id); return; }
    args[0] = (uint64_t)(uint32_t)id;
    args[1] = best;
    args[2] = 1;
    if (!native_run(RVA_NAT_BLIP_SPRITE, args, NULL)) { x_fault(X_OBJ, "giving a marker its icon"); return; }
    logf_("markers: marker %d has the lab icon now", id);
}

/* 1 done, 0 not possible (none of the game's scripts to borrow), -1 the command faulted. */
static int native_under_script(uint64_t rva, uint64_t *args, void *ret) {
    uint64_t block, thread, run, old = 0, seen = 0;
    uint32_t id = 0;
    int count = 0, done = 0;
    block = rd64((uint64_t)__readgsqword(0x58));
    thread = thread_with_handler(g_borrow_id, &id, &count);
    run = thread ? rd64(thread + OFF_THREAD_RUN) : 0;
    if (block < 0x10000 || run < 0x10000 || !rd(block + OFF_TLS_SCRIPT_CONTEXT, &old, 8)) return 0;
    __try {
        *(uint64_t *)(block + OFF_TLS_SCRIPT_CONTEXT) = run;
        seen = ((FnScriptHandler)(g_base + RVA_FN_SCRIPT_HANDLER))();
        if (seen > 0x10000 && seen == rd64(thread + OFF_THREAD_HANDLER)) done = native_run(rva, args, ret) ? 1 : -1;
    } __except (EXCEPTION_EXECUTE_HANDLER) { done = -1; }
    __try { *(uint64_t *)(block + OFF_TLS_SCRIPT_CONTEXT) = old; } __except (EXCEPTION_EXECUTE_HANDLER) { }
    return done;
}

static bool nav_slot_native(uint64_t rva, int slot, uint64_t *ret) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    args[0] = (uint64_t)(uint32_t)slot;
    return native_run(rva, args, ret);
}

static void nav_stop(void) {
    if (g_nav_live < 0) return;
    g_nav_live = -1;
    g_nav_found = false;
    if (!nav_slot_native(RVA_NAT_GPS_STOP, g_nav_slot, NULL)) x_fault(X_NAV, "taking the route off the satnav");
}

/* Asks the game for the route. way: 0..NAV_WAYS-1 as above; a slot the script named is used as it is. */
static void nav_ask(int n, int way) {
    __declspec(align(16)) uint64_t args[8] = { 0 };
    uint64_t form = (uint64_t)g_nav_form;
    const Nav *v = &g_navs[n];
    int slot = v->slot >= 0 ? v->slot : (way < 2 ? 2 : 1), done;
    if (slot < 0 || slot > 3) return;
    if (slot < 2) {                                 /* the game's own slots: only when empty */
        uint64_t has[4] = { 0 };
        if (!nav_slot_native(RVA_NAT_GPS_HAS, slot, has)) { x_fault(X_NAV, "asking the satnav whether it has a route"); return; }
        if (has[0] & 0xFF) { if (g_nav_said++ < 12) logf_("satnav: slot %d holds a route of the game's; left alone", slot); return; }
    }
    args[0] = (uint64_t)&form;
    memset(g_nav_form, 0, sizeof g_nav_form);
    *(const NavType **)g_nav_form = &g_nav_kind_form;
    if (g_nav_asks < 3) x_begin(X_NAV);
    g_nav_asks++;
    if (!native_run(RVA_NAT_GPS_DEFAULT, args, NULL)) { x_fault(X_NAV, "filling in the satnav's form"); return; }
    memset(&g_nav_to, 0, sizeof g_nav_to);
    g_nav_to.kind = &g_nav_kind_place;
    memcpy(g_nav_to.place, v->pos, sizeof v->pos);
    *(uint32_t *)(g_nav_form + 0x08) = (uint32_t)slot;
    *(uint32_t *)(g_nav_form + 0x1c) = NAV_COLOUR;
    *(uint64_t *)(g_nav_form + 0x28) = 0;                             /* no further settings: the game's own */
    *(uint64_t *)(g_nav_form + 0x30) = (uint64_t)&g_nav_to.kind;
    done = (way & 1) ? native_under_script(RVA_NAT_GPS_START, args, NULL) : (native_run(RVA_NAT_GPS_START, args, NULL) ? 1 : -1);
    if (done < 0) { x_fault(X_NAV, "asking the satnav for a route"); return; }
    if (done == 0) { if (g_nav_said++ < 4) logf_("satnav: none of the game's scripts to ask under; the next way is tried"); return; }
    g_nav_live = n;
    g_nav_slot = slot;
    g_nav_found = false;
    {   /* drawn, in case the slot was switched to "not drawn" before */
        __declspec(align(16)) uint64_t show[8] = { 0 };
        show[0] = (uint64_t)(uint32_t)slot;
        show[1] = 1;
        if (!native_run(RVA_NAT_GPS_SHOW, show, NULL)) { x_fault(X_NAV, "switching the route's drawing on"); return; }
    }
    if (g_nav_said++ < 12)
        logf_("satnav: asked for a route to %s (%.1f %.1f %.1f), slot %d, %s", n == 0 ? "the drop-off" : n == 1 ? "the Plug" : n == 2 ? "the Cook" : "a gang's leader", v->pos[0], v->pos[1], v->pos[2],
              slot, (way & 1) ? "under one of the game's scripts" : "as the command is");
}

static void handle_navi(const char *m) {
    float pos[3] = { 0, 0, 0 };
    int n = 0, used = 0, slot = -1, k;
    Nav *v;
    if (sscanf_s(m, "%d %n", &n, &used) < 1 || n < 1 || n > NAVS || used == 0) return;
    m += used;
    v = &g_navs[n - 1];
    if (m[0] == 'o') {
        if (!v->on) return;
        v->on = false;
        if (g_nav_want == n - 1) {          /* another one that is on takes its place */
            g_nav_want = -1;
            for (k = 0; k < NAVS; k++) if (g_navs[k].on) g_nav_want = k;
            g_nav_dirty = true;
        }
        return;
    }
    if (sscanf_s(m, "%f %f %f %d", &pos[0], &pos[1], &pos[2], &slot) < 3) return;
    if (!(pos[0] > -100000.0f && pos[0] < 100000.0f && pos[1] > -100000.0f && pos[1] < 100000.0f && pos[2] > -2000.0f && pos[2] < 5000.0f)) return;
    if (slot < 0 || slot > 3) slot = -1;
    if (v->on && g_nav_want == n - 1 && v->slot == slot && fabsf(v->pos[0] - pos[0]) < 0.5f && fabsf(v->pos[1] - pos[1]) < 0.5f) return;
    v->on = true;
    v->slot = slot;
    memcpy(v->pos, pos, sizeof v->pos);
    g_nav_want = n - 1;
    g_nav_dirty = true;
}

/* Every tick. 0.15.1: asked once and then left alone. 0.15.0 looked after four seconds, and
 * with no route yet took the request off and made another, over and over: the path never had
 * the time to come, and every taking-off also emptied the game's list of script routes, so
 * the scripts put theirs back and made their marker anew, which made it flash. Now the slot
 * is looked at every two seconds; the request is only made again after thirty seconds with
 * neither a route nor one being worked out, and nothing is taken off before the scripts say so. */
static void nav_step(void) {
    uint64_t ret[4] = { 0 };
    bool has = false, pending = false;
    float metres = 0;
    if (g_state != 1) return;
    if (!x_on(X_NAV)) { g_nav_live = -1; return; }
    if (g_nav_dirty) {
        g_nav_dirty = false;
        nav_stop();
        if (g_nav_want < 0 || !x_on(X_NAV)) return;
        g_nav_way = 0;
        g_nav_age = 0;
        nav_ask(g_nav_want, 0);
        g_nav_wait = 86;                         /* two seconds */
        return;
    }
    if (g_nav_want < 0 || --g_nav_wait > 0) return;
    g_nav_wait = 86;
    g_nav_age += 2;
    if (g_nav_live >= 0) {
        if (!nav_slot_native(RVA_NAT_GPS_HAS, g_nav_slot, ret)) { x_fault(X_NAV, "asking the satnav whether it has the route"); return; }
        has = (ret[0] & 0xFF) != 0;
        ret[0] = 0;
        if (!has && nav_slot_native(RVA_NAT_GPS_PENDING, g_nav_slot, ret)) pending = (ret[0] & 0xFF) != 0;
    }
    if (has) {
        ret[0] = 0;
        if (nav_slot_native(RVA_NAT_GPS_LENGTH, g_nav_slot, ret)) memcpy(&metres, ret, 4);
        if (!g_nav_found && g_nav_said++ < 40) logf_("satnav: the route is on, slot %d, %.0f m, %d s after it was asked for", g_nav_slot, metres, g_nav_age);
        g_nav_found = true;
        g_nav_age = 0;
        return;
    }
    if (g_nav_found) {
        g_nav_found = false;
        g_nav_age = 20;                          /* asked for again in ten seconds */
        if (g_nav_said++ < 40) logf_("satnav: the route in slot %d is gone (%s)", g_nav_slot, pending ? "the game is working one out" : "none being worked out");
        return;
    }
    if (g_nav_age < (pending ? 120 : 30)) return;
    if (g_nav_said++ < 40)
        logf_("satnav: no route in slot %d after %d s (%s); asked for again", g_nav_slot, g_nav_age, pending ? "the game is still working one out" : "none being worked out");
    g_nav_age = 0;
    if (!x_on(X_NAV)) return;
    nav_ask(g_nav_want, 0);
}

static void on_tick(void *user) {
    (void)user;
    if (!H) return;
    pad_step();
    block_controls();
    sale_step();
    if (g_state < 0) return;
    g_tick++;
    if (g_state == 0) {
        if (g_tick % 120) return;
        g_base = find_game();
        if (g_base == 0) return;
        if (!find_log_path()) { disable("cannot work out where vise.log is"); return; }
        g_state = 1;
        open_log();
        logf_("ready, game base=0x%llX", (unsigned long long)g_base);
        note_check();
        x_read(NULL, NULL);
        return;
    }
    poll_log();
    if (g_state == 1) peds_step();
    x_step();
    car_step();
    handover_step();
    risk_step();
    body_step();
    rival_step();
    buy_step();         /* 0.56.0 */
    dealer_step();
    worth_step();
    gfx_step();
    nav_step();
    prop_step();
    if (g_tick % 10 == 4) wear_step();      /* 0.50.0 */
}

__declspec(dllexport) int vise_plugin_init(const Host *host, Info *info) {
    uint64_t tick_handle = 0;
    if (!host) return 1;
    if (host->struct_size < 0x58 || host->abi_major != 1 || host->abi_minor < 1) return 2;
    if (!info) return 1;
    info->struct_size = sizeof *info;
    info->abi = 0x10001;
    info->name.ptr = "drug-inv";        info->name.len = 8;
    info->version.ptr = "0.59.0";        info->version.len = 6;
    info->author.ptr = "local";         info->author.len = 5;
    H = host;
    logf_("loaded");
    if (host->struct_size >= 0x70 && host->abi_minor >= 3 && host->subscribe_event) {      /* 0.57.0 */
        static const char ev_name[] = "drug_gfx";
        Str name;
        uint64_t ev_handle = 0;
        name.ptr = ev_name;
        name.len = sizeof ev_name - 1;
        g_gfx_events = host->subscribe_event(host->ctx, &name, gfx_event, NULL, &ev_handle) == 0;
        logf_("gfx: %s", g_gfx_events ? "the app's drawing is taken by event" : "this VISE gave no event subscription: the app's drawing comes through vise.log");
    }
    if (!host->register_tick) return 3;
    return host->register_tick(host->ctx, on_tick, NULL, &tick_handle);
}

/* For the test without the game (offline-test\vlua.exe with an [extra plugin], see its README):
 * what the controller routine answers for a key. */
__declspec(dllexport) int drug_inv_pad_test(int vk) {
    return pad_keystate(vk) != 0;
}

/* And what a DualSense report reads as (bit n = gamepad key code 0xC3 + n), -1 = not a state report. */
/* Is the menu asking for the game's controls to be held right now? (0xDA through drug_inv_pad_test asks.) */
__declspec(dllexport) int drug_inv_block_test(void) {
    return g_block_until != 0 && GetTickCount64() < g_block_until;
}

/* Is the drop-off script asking for the lock-on sale right now? (0x97 through drug_inv_pad_test asks.)
 * Bit 0: asked; bit 1: the plugin says it can tell a lock-on (never without the game). */
__declspec(dllexport) int drug_inv_sale_test(void) {
    return (g_sale_until != 0 && GetTickCount64() < g_sale_until ? 1 : 0) | (pad_keystate(VK_SALE_ALIVE) ? 2 : 0);
}

/* What a "CUST P ..." line leaves the prompt's text as (for the test): the serial in the high bits. */
__declspec(dllexport) const char *drug_inv_prompt_test(const char *line, int *serial, unsigned *control, int *mode) {
    if (line) sale_settings(line);
    if (serial) *serial = g_pset.serial;
    if (control) *control = g_pset.control;
    if (mode) *mode = g_pset.mode;
    return g_pset.text;
}

__declspec(dllexport) int drug_inv_options_test(const char *line, int *type, int *priority, int *entity) {
    if (line) sale_options(line);
    if (type) *type = g_pset.type;
    if (priority) *priority = g_pset.priority;
    if (entity) *entity = g_pset.entity;
    return g_pset.serial;
}

/* The crash guard's rule, without the game: `note` is what the "being created" note said
 * ("<step> <1 for a customer>"), `skip` what was known before ("<bits> <strikes> <customer strikes>").
 * Returns the new bits, and through the pointers the strikes and whether customers are off. */
__declspec(dllexport) int drug_inv_guard_test(const char *skip, const char *note, int *cust_strikes, int *off) {
    wchar_t dir[MAX_PATH], a[MAX_PATH * 2], b[MAX_PATH * 2], c[MAX_PATH * 2];
    GetTempPathW(MAX_PATH, dir);
    _snwprintf_s(a, MAX_PATH * 2, _TRUNCATE, L"%sdrug_guard_test.creating", dir);
    _snwprintf_s(b, MAX_PATH * 2, _TRUNCATE, L"%sdrug_guard_test.skip", dir);
    _snwprintf_s(c, MAX_PATH * 2, _TRUNCATE, L"%sdrug_guard_test.log", dir);
    DeleteFileW(a); DeleteFileW(b); DeleteFileW(c);
    if (skip) file_put(b, skip);
    if (note) file_put(a, note);
    g_skip = g_strikes = g_cust_strikes = 0;
    g_plug.blocked = g_cookman.blocked = g_cust.blocked = false;
        for (int w = 0; w < MAX_WORK; w++) g_work[w]->blocked = false;
    guard_read(a, b, c);
    if (cust_strikes) *cust_strikes = g_cust_strikes;
    if (off) *off = cust_off() ? 1 : 0;
    DeleteFileW(a); DeleteFileW(b); DeleteFileW(c);
    return g_skip;
}

/* 0.58.5: the note as a ped's steps write it. what 0: step `stage` for a customer or not; 1: take
 * the note away; 2: what guard_read makes of the note as it stands (the handle still open on it).
 * 3: the step written the 0.58.1 way (a file made, written and closed), to compare the cost.
 * Returns the note's size on disk (-1: no such file); for what 2, the customers' strikes. */
__declspec(dllexport) int drug_inv_note_test(int what, int stage, int cust) {
    wchar_t dir[MAX_PATH], b[MAX_PATH * 2], c[MAX_PATH * 2];
    static wchar_t a[MAX_PATH * 2];
    static Slot who;
    WIN32_FILE_ATTRIBUTE_DATA fa;
    GetTempPathW(MAX_PATH, dir);
    _snwprintf_s(a, MAX_PATH * 2, _TRUNCATE, L"%sdrug_note_test.creating", dir);
    if (wcscmp(g_note_path, a) != 0) { note_close(); wcscpy_s(g_note_path, MAX_PATH * 2, a); }
    if (what == 0) { who.customer = cust != 0; note_stage(&who, stage); }
    else if (what == 1) note_remove();
    else if (what == 3) {                   /* the 0.58.1 way, to compare what the two cost */
        char text[24];
        _snprintf_s(text, sizeof text, _TRUNCATE, "%d %d", stage, cust ? 1 : 0);
        file_put_soon(a, text);
    } else {
        _snwprintf_s(b, MAX_PATH * 2, _TRUNCATE, L"%sdrug_note_test.skip", dir);
        _snwprintf_s(c, MAX_PATH * 2, _TRUNCATE, L"%sdrug_note_test.log", dir);
        DeleteFileW(b); DeleteFileW(c);
        g_skip = g_strikes = g_cust_strikes = 0;
        guard_read(a, b, c);
        DeleteFileW(b); DeleteFileW(c);
        return g_cust_strikes * 100 + g_strikes;
    }
    if (!GetFileAttributesExW(a, GetFileExInfoStandard, &fa)) return -1;
    return (int)fa.nFileSizeLow;
}

/* Is drug_plug.luau asking for the lock-on to the Plug right now? (0x96 through drug_inv_pad_test asks.) */
__declspec(dllexport) int drug_inv_deal_test(void) {
    return (g_deal_until != 0 && GetTickCount64() < g_deal_until ? 1 : 0) | (pad_keystate(VK_DEAL_ALIVE) ? 2 : 0);
}

/* What a "PLUG T ..." line leaves the Plug's prompt saying. */
__declspec(dllexport) const char *drug_inv_deal_text_test(const char *line) {
    if (line) deal_text(line);
    return g_deal_words;
}

/* The game's hash of a marker style's name. */
__declspec(dllexport) unsigned drug_inv_style_test(const char *name) {
    return style_hash(name, strlen(name));
}

/* Where the car goes for a Plug at (x, y, z) facing `heading`: out[0..2] the spot, out[3] its heading. */
__declspec(dllexport) void drug_inv_car_test(float x, float y, float z, float heading, float back, float *out) {
    float pos[3] = { x, y, z };
    car_spot(pos, heading, back, out, out + 3);
}

/* The way hand-over number n (from 0) is done when `asked` is asked for. */
__declspec(dllexport) int drug_inv_hand_test(int asked, int n) {
    return hand_way(asked, n);
}

/* Which of a car's doors is opened when door `asked` is asked for (ids as the game numbers them). */
__declspec(dllexport) int drug_inv_door_test(const int *ids, int n, int asked) {
    return car_door_pick(ids, n, asked);
}

/* The extras' guard without the game: `off` is what was switched off before, `note` what the
 * "doing" note said. Returns what is switched off now (1 markers, 2 the car, 4 hand-overs). */
__declspec(dllexport) int drug_inv_extras_test(const char *off, const char *note) {
    wchar_t dir[MAX_PATH], a[MAX_PATH * 2], b[MAX_PATH * 2];
    GetTempPathW(MAX_PATH, dir);
    _snwprintf_s(a, MAX_PATH * 2, _TRUNCATE, L"%sdrug_extras_test.doing", dir);
    _snwprintf_s(b, MAX_PATH * 2, _TRUNCATE, L"%sdrug_extras_test.off", dir);
    DeleteFileW(a); DeleteFileW(b);
    if (off) file_put(b, off);
    if (note) file_put(a, note);
    x_read(a, b);
    DeleteFileW(a); DeleteFileW(b);
    return g_x_off;
}

/* A line as the scripts write it, without the game: nothing may happen, and nothing may fault. */
__declspec(dllexport) int drug_inv_line_test(const char *line) {
    handle_line(line, strlen(line));
    return (g_marks[0].on ? 1 : 0) | (g_marks[1].on ? 2 : 0) | (g_car_plug.wait > 0 || g_car_plug.look > 0 || g_car_crew.wait > 0 || g_car_crew.look > 0 ? 4 : 0) | (g_hold > 0 || g_restill > 0 ? 8 : 0)
         | (g_risk_mode != RISK_NONE || g_risk_key != 0 || g_foe0.wait > 0 || g_cust.riding || g_crew_state != 0 ? 16 : 0);
}

__declspec(dllexport) int drug_inv_ds_test(const unsigned char *report, unsigned len, int bluetooth) {
    return ds_parse(report, len, bluetooth != 0);
}

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID reserved) {
    if (reason == DLL_PROCESS_ATTACH) { g_self = inst; DisableThreadLibraryCalls(inst); }
    /* 0.53.2 ("the customers with guards guards arent spawning"): the note that says a risky thing
     * is being used stayed on disk when the game was simply closed within five seconds of it, and
     * the next start read that as a crash and switched robbers, gangs and guards off for good.
     * The game closing in the ordinary way (reserved is set) takes the note with it; a crash
     * never gets here, so that still leaves the note. */
    if (reason == DLL_PROCESS_DETACH && reserved != NULL && g_x_note[0] != 0) DeleteFileW(g_x_note);
    if (reason == DLL_PROCESS_DETACH && reserved != NULL && g_note_path[0] != 0) { note_close(); DeleteFileW(g_note_path); }   /* 0.53.4: the peds' note as well; 0.58.5: its handle first */
    return TRUE;
}

/* 0.12.0, for the test: what an order is for a roll of 0..99 (0 ordinary, 1 a stick-up, 2 a trap). */
__declspec(dllexport) int drug_inv_risk_test(int roll, int rob, int gang) {
    return risk_pick(roll, rob, gang);
}

/* What a "RISK ..." line leaves the settings as: robber %, gang % * 1000, size * 1000000, cash % * 10000000. */
__declspec(dllexport) int drug_inv_risk_set_test(const char *line) {
    if (line) risk_settings(line);
    return g_rset.rob + g_rset.gang * 1000 + g_rset.size * 1000000 + g_rset.cash * 10000000;
}

/* 0.13.0, for the test: what a "CREW ..." line leaves the guards of the next order as, and where
 * guard i stands for a customer at (x, y) facing `heading`. */
__declspec(dllexport) int drug_inv_crew_test(const char *line) {
    if (line) crew_settings(line);
    return g_crew_want + g_crew_state * 10;
}
__declspec(dllexport) void drug_inv_crew_place_test(int i, float x, float y, float heading, float *out2) {
    crew_place(i, x, y, heading, out2);
}

