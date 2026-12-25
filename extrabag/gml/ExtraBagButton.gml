// The button to the left of the hotbar. It's part of the hotbar, so it comes and goes with it.

function extrabag_used() {
    var _b = extrabag_bag(), _n = 0;
    for (var _i = 0; _i < _b.size(); _i++) { if (_b.slot(_i).count > 0) { _n++; } }
    return _n;
}
function extrabag_button_step() {
    var _rt = extrabag_rt(), _bar = ANCHOR.get_menu(Menu.Toolbar), _b = _rt.button;
    if (_b != undefined && (_bar == undefined || _b.bar != _bar || _b.node.freed || _b.node.marked_for_death)) { _b = undefined; _rt.button = undefined; }
    if (_bar == undefined || !extrabag_cfg().show_button) { return; }
    if (_b == undefined) {
        var _spr = try_string_to_asset("spr_extrabag_button");
        if (_spr == undefined) { return; }
        var _node = ANCHOR.sprite(_bar.backplate)
            .set_align(Align.LeftOut, Align.Middle)
            .set_xy(-12, 1)
            .set_sprite(_spr)
            .set_speed(0)
            .set_tap_sound(undefined)
            .set_label("extrabag_button")
            .listen_for_hovers()
            .set_think_callback(extrabag_button_think);
        var _icon = ANCHOR.sprite(_node).set_align(Align.Center, Align.Middle).set_sprite(string_to_asset("spr_ui_item_large_pouch"));
        var _text = ANCHOR.sprite(_node).set_align(Align.RightIn, Align.BottomIn).set_xy(-3, -3).set_sprite(spr_ui_hud_item_count_baked_text).set_speed(0).set_enabled(false);
        _b = { bar: _bar, node: _node, icon: _icon, text: _text, used: -1 };
        _rt.button = _b;
    }
    var _u = extrabag_used();
    if (_u != _b.used) { _b.used = _u; _b.text.set_index(_u); _b.text.set_enabled(_u > 0); }
    _b.node.set_y(1 - extrabag_hint_height(_b.node));
    if (_rt.pulse > 0) { _rt.pulse--; }
    _b.icon.set_y(_rt.pulse > 0 ? -round(abs(sin(_rt.pulse * 0.26)) * 4) : 0);
}
// The game shows its key hints in the bottom left corner. On small screens they reach this far, so step above them.
function extrabag_hint_height(_node) {
    var _g = GLYPH_GUIDE;
    if (_g == undefined || _g.canvas == undefined || !_g.canvas.get_enabled() || _g.canvas.get_alpha() <= 0) { return 0; }
    var _left = floor((ANCHOR.screen_canvas_size.x - 218) / 2) - 12 - _node.get_width();
    return 4 + _g.backplate.get_width() > _left ? _g.backplate.get_height() + 4 : 0;
}
// Mouse only, like the hotbar slots: the talk key must keep working while the pointer happens to rest here.
function extrabag_button_think() {
    var _rt = extrabag_rt(), _b = _rt.button;
    if (_b == undefined) { return; }
    var _over = _b.node.is_hovered();
    _b.node.set_index(_over ? 1 : 0);
    if (!_over) { _rt.pressed = false; return; }
    if (INPUT.take_press(InputId.LeftMouse)) { _rt.pressed = true; }
    if (_rt.pressed && mouse_check_button_released(mb_left)) {
        _rt.pressed = false;
        TANGO.play("SoundEffects/UI/UIClick");
        extrabag_open();
    }
}
