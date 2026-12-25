// A second bag that catches what no longer fits in your own.
//
// Your real inventory keeps its size, because the game's bag upgrades only work at exactly 10 or 20 slots.
// Instead, the few questions the game asks your inventory ("is there room?", "how many are there?", "take
// these") are answered for both bags together. Your own slots always come first, for adding and for taking.

function extrabag_rt() {
    if (global[$ "__extrabag"] == undefined) {
        global.__extrabag = {
            registered: false,
            hotkeys: false,
            cfg: undefined,
            bag: undefined,        // the 28 slots
            node: undefined,       // how the game's "every item the player owns" list sees the bag
            watch: undefined,
            raw: false,            // true while your own inventory is being sorted
            menu: undefined,       // the bag window, while open
            button: undefined,
            pressed: false,
            pulse: 0,
            parked: [],            // saved entries this game version can't read; written back untouched
            verify: undefined,     // which saved copy to trust, checked once the save's date is known
        };
    }
    return global.__extrabag;
}
function extrabag_bag() {
    var _rt = extrabag_rt();
    if (_rt.bag == undefined) { extrabag_new_bag(); }
    return _rt.bag;
}
function extrabag_new_bag() {
    var _rt = extrabag_rt();
    if (_rt.node != undefined && STORAGE_NODES != undefined) {
        var _at = STORAGE_NODES.find_lazy(_rt.node);
        if (_at != undefined && _at != -1) { STORAGE_NODES.remove(_at); }
    }
    _rt.bag = Inventory(EXTRABAG_SIZE);
    // Not used for crafting through this list: crafting already sees the bag through your inventory.
    _rt.node = { inventory: _rt.bag, use_in_crafting: false, prototype: { interaction_chest: undefined }, renderer: undefined, extrabag: true };
    _rt.watch = new InventorySubscriber(_rt.bag);
    _rt.watch.pull();
    _rt.parked = [];
    _rt.verify = undefined;
}

// Settings live in mod_data/extrabag/extrabag.json
function extrabag_cfg() {
    var _rt = extrabag_rt();
    if (_rt.cfg != undefined) { return _rt.cfg; }
    var _src = mmapi_config_read_valid(EXTRABAG_NAME, 1), _k = _src[$ "bag_key"];
    _rt.cfg = {
        bag_key: (is_string(_k) && mmapi_hotkey_binding_from_name(_k) != undefined) ? _k : "B",
        show_button: mmapi_config_bool(_src, "show_button", true),
    };
    mmapi_config_write(EXTRABAG_NAME, 1, _rt.cfg);
    return _rt.cfg;
}

// ---- your inventory, extended ----
// Runs until it has been done once for the current player; loading a save makes a new player.
function extrabag_attach() {
    if (ARI == undefined || ARI.inventory == undefined) { return; }
    var _inv = ARI.inventory;
    if (_inv[$ "extrabag_base_add"] != undefined) { return; }
    _inv.extrabag_base_add = _inv.add;
    _inv.extrabag_base_remove = _inv.remove;
    _inv.extrabag_base_room = _inv.room_for_item;
    _inv.extrabag_base_quantity = _inv.item_id_quantity;
    _inv.extrabag_base_tagged = _inv.slots_with_item_tag;
    _inv.extrabag_base_sort = _inv.sort;
    _inv.add = extrabag_inv_add;
    _inv.remove = extrabag_inv_remove;
    _inv.room_for_item = extrabag_inv_room;
    _inv.item_id_quantity = extrabag_inv_quantity;
    _inv.slots_with_item_tag = extrabag_inv_tagged;
    _inv.sort = extrabag_inv_sort;
}
// In a chest, in the bag window and on the inventory page you move things by hand, so nothing slips away there.
function extrabag_catches() {
    if (extrabag_rt().raw) { return false; }
    for (var _i = 0, _n = ANCHOR.open_menus.count(); _i < _n; _i++) {
        var _m = ANCHOR.open_menus.get(_i);
        if ((_m.type == Menu.Storage || _m.type == Menu.Journal) && !_m.close_requested) { return false; }
    }
    return true;
}
// In the functions below, "self" is your inventory.
function extrabag_inv_room(_item) {
    var _r = self.extrabag_base_room(_item);
    return extrabag_catches() ? _r + extrabag_bag().room_for_item(_item) : _r;
}
function extrabag_inv_add(_item, _count = 1) {
    var _left = self.extrabag_base_add(_item, _count);
    if (_left <= 0 || !extrabag_catches()) { return _left; }
    return extrabag_bag().add(is_struct(_item) ? _item.clone() : _item, _left);
}
function extrabag_inv_quantity(_id) {
    return self.extrabag_base_quantity(_id) + extrabag_bag().item_id_quantity(_id);
}
function extrabag_inv_remove(_id, _count = 1) {
    var _own = min(_count, self.extrabag_base_quantity(_id));
    if (_own > 0) { self.extrabag_base_remove(_id, _own); }
    if (_count > _own) { extrabag_bag().remove(_id, _count - _own); }
}
function extrabag_inv_tagged(_tag) {
    var _l = self.extrabag_base_tagged(_tag), _b = extrabag_bag().slots_with_item_tag(_tag);
    for (var _i = 0, _n = _b.count(); _i < _n; _i++) { _l.push(_b.get(_i)); }
    return _l;
}
function extrabag_inv_sort() {
    var _rt = extrabag_rt();
    _rt.raw = true;
    try { self.extrabag_base_sort(); } catch (_err) { _rt.raw = false; throw _err; }
    _rt.raw = false;
}

// ---- every frame ----
function extrabag_tick() {
    var _rt = extrabag_rt();
    if (!_rt.hotkeys) {
        _rt.hotkeys = true;
        var _b = mmapi_hotkey_binding_from_name(extrabag_cfg().bag_key);
        if (_b != undefined) { mmapi_hotkey_register_binding(_b, extrabag_key); }
    }
    if (!instance_exists(Game) || !is_world_room(room())) { return; }
    extrabag_bag();
    extrabag_attach();
    if (!STORAGE_NODES.contains(_rt.node)) { STORAGE_NODES.push(_rt.node); }
    if (_rt.verify != undefined) { extrabag_verify(); }
    if (!instance_exists(obj_ari)) { return; }
    extrabag_watch();
    extrabag_button_step();
}
// Something went in or out: note new items for the almanac, let items on the ground try again.
function extrabag_watch() {
    var _rt = extrabag_rt(), _up = _rt.watch.pull();
    if (_up.is_empty()) { return; }
    for (var _i = 0, _n = _up.count(); _i < _n; _i++) {
        var _s = _up.get(_i);
        if (_s.item != undefined && !ARI.items_acquired[_s.item.item_id]) { ARI.mark_item_as_acquired(_s.item.item_id); }
    }
    with (obj_item) { self.update_can_chase(); }
    refresh_achievements([Requirement.CompletedAlmanac]);
    if (extrabag_menu_open() == undefined) { _rt.pulse = 24; }
}

// ---- opening and closing ----
function extrabag_menu_open() {
    var _rt = extrabag_rt();
    if (_rt.menu != undefined && (_rt.menu.close_requested || !ANCHOR.open_menus.contains(_rt.menu))) { _rt.menu = undefined; }
    return _rt.menu;
}
function extrabag_can_open() {
    return instance_exists(Game) && instance_exists(obj_ari) && is_world_room(room()) && !game_paused() && !MIST.is_running()
        && ARI.end_of_day_status == undefined && ANCHOR.text_input_node == undefined && !TAXI.is_traveling()
        && ANCHOR.get_menu(Menu.Storage) == undefined && obj_ari.fsm.current_state_id() != PlayerState.Dummy && obj_ari.is_in_normal_state();
}
function extrabag_key() {
    var _m = extrabag_menu_open();
    if (_m != undefined) { if (!ANCHOR.popup_is_open()) { _m.close(); } return; }
    extrabag_open();
}
function extrabag_open() {
    if (!extrabag_can_open()) { return; }
    extrabag_attach();
    obj_ari.set_idle_simple();
    var _m = ANCHOR.spawn_menu(Menu.Storage)
        .set_inventories(extrabag_bag(), ARI.inventory)
        .with_pull_button(false)
        .with_left_banner()
        .with_right_banner()
        .with_right_help_button()
        .build();
    // A chest locks its items while your own bag is full. Here that is the normal case, so allow swapping.
    _m.left_menu.transfer_only(false);
    _m.right_menu.transfer_only(false);
    _m.left_menu.refresh();
    _m.right_menu.refresh();
    extrabag_rt().menu = _m;
}
