class_name NPCPalette

# Fixed colors for NPCs instead of fully random RGB. Skins are soft, non-human
# tones for the head and hands; shirts are darker so the head stands out.
# NPC picks one of each at random unless skin_index / shirt_index is set.

const SKINS: Array[Color] = [
	Color("8fd3b6"), # mint
	Color("8ec5e8"), # sky
	Color("b9a3e3"), # lilac
	Color("f29e8e"), # coral
	Color("f2d38a"), # butter
	Color("a9c08f"), # sage
	Color("e8a0bf"), # rose
	Color("d08b5b"), # clay
	Color("8c9bb0"), # slate
	Color("f5c0a0"), # peach
]

const SHIRTS: Array[Color] = [
	Color("2b2a33"), # ink
	Color("2f4a6d"), # navy
	Color("3e6b48"), # forest
	Color("9b3d32"), # brick
	Color("c9962e"), # mustard
	Color("6a4c7a"), # plum
	Color("2f7f7a"), # teal
]

static func pick(colors: Array[Color], index: int) -> Color:
	if index < 0 or index >= colors.size():
		return colors.pick_random()
	return colors[index]
