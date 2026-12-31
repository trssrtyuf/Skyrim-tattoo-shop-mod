Scriptname SlaveTats Hidden
bool Function query_available_tattoos(int template, int matches, int applied = 0, string domain = "default") global native
int Function add_and_get_tattoo(Actor target, int tattoo, int slot = -1, bool ignore_lock = False, bool silent = False, bool try_upgrade = True) global native
bool Function remove_tattoo_from_slot(Actor target, string area, int slot, bool ignore_lock = False, bool silent = False) global native
bool Function synchronize_tattoos(Actor target, bool silent = false) global native
int Function compile_cache() global native
