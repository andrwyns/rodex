--!strict
-- Client-readable configuration. Nothing secret belongs here.
return {
	COIN_RESPAWN = 10,
	COIN_MAX_DISTANCE = 12,
	PRODUCTS = { [1001] = 100 } :: { [number]: number }, -- developer product ID -> coins
}
