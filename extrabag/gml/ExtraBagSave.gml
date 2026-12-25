// The bag is kept next to your saves, never inside them: one file for each save file, written at the same
// moment as that save. Loading an older save brings back the bag exactly as it was in that save.

function extrabag_file(_save_path) {
    var _n = _save_path;
    for (var _i = string_length(_n); _i >= 1; _i--) {
        var _c = string_char_at(_n, _i);
        if (_c == "/" || _c == "\\") { _n = string_copy(_n, _i + 1, string_length(_n)); break; }
    }
    return mmapi_mod_data_dir(EXTRABAG_NAME) + "/saves/" + _n + ".json";
}
function extrabag_on_saving(_ctx) {
    var _rt = extrabag_rt(), _path = extrabag_file(_ctx.save_path), _dir = mmapi_mod_data_dir(EXTRABAG_NAME) + "/saves";
    var _slots = extrabag_bag().serialize();
    if (!directory_exists(_dir)) { directory_create(_dir); }
    // keep the previous version too, in case the save itself is put back from a backup
    if (file_exists(_path)) {
        var _old = try_read_json_file(_path, undefined, false);
        if (_old != undefined) { save_json_file(_path + ".bak", _old); }
    }
    save_json_file(_path, { version: 1, date: int64(CALENDAR.time), slots: _slots, parked: _rt.parked });
}
function extrabag_on_loaded(_ctx) {
    var _rt = extrabag_rt(), _path = extrabag_file(_ctx.save_path);
    extrabag_new_bag();
    if (STORAGE_NODES != undefined && !STORAGE_NODES.contains(_rt.node)) { STORAGE_NODES.push(_rt.node); }
    var _main = file_exists(_path) ? try_read_json_file(_path, undefined, false) : undefined;
    var _bak = file_exists(_path + ".bak") ? try_read_json_file(_path + ".bak", undefined, false) : undefined;
    var _use = _main ?? _bak;
    if (_use == undefined) { return; }                                 // a save from before this mod: the bag starts empty
    extrabag_fill(_use);
    if (_main != undefined && _bak != undefined) { _rt.verify = { main: _main, bak: _bak }; }
}
function extrabag_fill(_data) {
    var _rt = extrabag_rt(), _bag = _rt.bag, _list = is_array(_data[$ "slots"]) ? _data.slots : [];
    _rt.parked = is_array(_data[$ "parked"]) ? _data.parked : [];
    _bag.resize(max(EXTRABAG_SIZE, array_length(_list)));             // never cut slots off that hold something
    for (var _i = 0; _i < _bag.size(); _i++) {
        var _s = _bag.slot(_i), _d = _i < array_length(_list) ? _list[_i] : undefined;
        _s.item = undefined;
        _s.count = 0;
        if (is_struct(_d) && _d[$ "item"] != undefined && (_d[$ "count"] ?? 0) > 0) {
            try { _s.item = deserialize_live_item(_d.item); _s.count = _d.count; }
            catch (_err) { _s.item = undefined; _s.count = 0; array_push(_rt.parked, _d); mmapi_log_warn(EXTRABAG_NAME, "kept an item this game version can't read"); }
        }
        _s.updates += 1;
    }
    _rt.watch.pull();
}
// The save's own date decides which copy belongs to it.
function extrabag_verify() {
    var _rt = extrabag_rt(), _v = _rt.verify, _now = CALENDAR.time;
    _rt.verify = undefined;
    if (_v.main[$ "date"] == _now || _v.bak[$ "date"] != _now) { return; }
    mmapi_log_info(EXTRABAG_NAME, "the save is older than the bag file, so the previous bag file is used");
    extrabag_fill(_v.bak);
}
function extrabag_on_title(_ctx) {
    var _rt = extrabag_rt();
    _rt.menu = undefined;
    _rt.button = undefined;
    _rt.pressed = false;
    extrabag_new_bag();                                               // a new farm starts with an empty bag
}
