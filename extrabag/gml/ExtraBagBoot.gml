// Mistria Extra Bag - boot. Only declarations and registrations run here; the game is still loading.

#macro EXTRABAG_VERSION "0.1.0"
#macro EXTRABAG_NAME "extrabag"
#macro EXTRABAG_SIZE 28

function extrabag_register_callbacks() {
    var _rt = extrabag_rt();
    if (_rt.registered) { return; }
    _rt.registered = true;
    mmapi_on("save.game_saving", extrabag_on_saving);
    mmapi_on("save.game_loaded", extrabag_on_loaded);
    mmapi_on("game.title_entered", extrabag_on_title);
    mmapi_register(extrabag_tick);
}

mmapi_mod_declare(EXTRABAG_NAME, EXTRABAG_VERSION);
extrabag_register_callbacks();
