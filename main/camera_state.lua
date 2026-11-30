--- The camera's horizontal follow, shared between the game script and the
--- render script. The render script owns the eye height, pitch and field of
--- view; the game only slides the view sideways by half the player's offset.
local M = {
    x = 0,
}

return M
