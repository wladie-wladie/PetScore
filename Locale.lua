local _, ns = ...

local en = {
    BEST_TANK = "Best tank", BEST_DPS = "Best damage", BEST_SOLO = "Best for solo", BEST_PVP = "Best in PvP",
    MORE_TANK = "Tougher tank", MORE_DPS = "More damage", MORE_SOLO = "Better solo", MORE_PVP = "Better in PvP",
    GOOD_TANK = "Good tank", GOOD_DPS = "Good damage", GOOD_SOLO = "Good for solo", GOOD_PVP = "Good in PvP",
    LESS_TANK = "but a weaker tank", LESS_DPS = "but less damage", LESS_SOLO = "but weaker solo", LESS_PVP = "but weaker in PvP",
    SAY_NO = "No better than yours", TEACHES = "Teaches something new", LATER = "tameable from level %d", FROM_LEVEL = "from level %d",
    CHIP_NEW = "new", CHIP_OTHER = "for others", CHIP_KNOWN = "learned", CHIP_LOWER = "have higher", CHIP_LEARNING = "learning", LEARN_HOW = "learning: fight at its side", CHIP_LACKS = "does not know", CHIP_YOURS = "you know it", CHIP_MAYBE = "not certain",
    TANK = "Tank", DPS = "Damage", SOLO = "Solo", PVP = "PvP",
    DAMAGE = "Damage", ARMOR = "Armor", HEALTH = "Health", SPEED = "Attack speed", SEC = "%.1f sec",
    RANK = "%s %d", NOT_TAMEABLE = "Not tameable",
    TITLE = "PetScore: best pets", ALL_LEVELS = "All levels", LEVEL = "Level %s", COL_BEAST = "Beast", COL_FAMILY = "Family",
    COL_LEVEL = "Level", COL_SPEED = "Speed", COL_ZONE = "Zone", COL_SCORE = "Score", EMPTY = "No beasts for your level yet.",
    HINT = "Mouse wheel scrolls. Hover a row for details. Equal scores: the stronger in all roles first.",
    HELP = "/petscore - best pets; /petscore options - settings; /petscore tooltip - tooltip on/off; /petscore target - card at the target on/off (move it with Alt); /petscore zone - beasts of the zone on/off; /petscore reset - everything back to its place; /petscore icons - nameplate icons on/off; /petscore xp - pet experience on/off; /petscore export - beasts missing in the data; /petscore debug - report for the author",
    ON = "on", OFF = "off", TOOLTIP = "Card on hover", ICONS = "Icons above beasts", DEBUG_TITLE = "PetScore: Ctrl+C to copy", LOADED = "ready. /petscore opens the list.",
    NOTHING_NEW = "nothing new yet: the data already has everything you have met.", FOOTER = "Version %s, data %s: %d beasts. Found by you: %d",
    YOUR_PET = "Your pet", OTHERS_PET = "a hunter's pet", TARGET_CARD = "Target card", RESET_DONE = "everything is back in its place.",
    UP_TO = "up to %d", TEACH_IT = "teach it", SOURCE = "%s, level %d, %s", ALL_LEARNED = "Knows everything for its level",
    PART_1 = "damage", PART_2 = "toughness", PART_3 = "ability", PART_4 = "speed", PART_5 = "attacks",
    ZONE_BETTER = "Better than your pet", ZONE_BEST = "Best beasts here", ZONE_CARD = "Zone list", ZONE_HINT = "Click: best pets of the zone and of the whole game. Drag: move", LEVEL_SHORT = "level %s",
    TAB_ZONE = "Zone", TAB_GAME = "BIS", GAME_NOTE = "At level 60, everything trained", ZONE_NONE = "Nobody here is better than your pet", IS_YOURS = "yours", PLACE_UNKNOWN = "place unknown",
    OPT_TARGET = "Rating card next to the target frame for beasts and hunters' pets. Move it with Alt and drag.",
    OPT_TOOLTIP = "Rating card above the tooltip when you hover over a beast.",
    OPT_ICONS = "The icon of an ability above a beast, only while you have not learned it.",
    OPT_STAR_NAME = "Star above the best beasts", OPT_STAR = "Marks the best beasts for your level, even if they teach nothing new.",
    OPT_ZONE = "Button with the best pets: of the zone and of the whole game. Drag to move.",
    OPT_XP = "Experience bar under the pet frame.",
    OPT_SCALE_NAME = "Size of the target card", OPT_SCALE = "Size of the card next to the target frame.",
    OPT_LIST_NAME = "Best pets", OPT_OPEN = "Open", OPT_LIST = "All beasts by role.",
    OPT_RESET_NAME = "Positions", OPT_RESET_DO = "Reset", OPT_RESET = "Puts the target card and the zone button back in place.",
    XP_BAR = "Pet experience", XP_TITLE = "Pet, level %d", XP_LEFT = "%s to level %d", XP_CAUGHT = "Your level: gains no experience for now",
    RARE = "rare", ELITE = "elite",
}
local ru = {
    BEST_TANK = "Лучший танк", BEST_DPS = "Лучший урон", BEST_SOLO = "Лучший для соло", BEST_PVP = "Лучший в PvP",
    MORE_TANK = "Крепче вашего", MORE_DPS = "Больше урона", MORE_SOLO = "Лучше для соло", MORE_PVP = "Лучше в PvP",
    GOOD_TANK = "Хороший танк", GOOD_DPS = "Хороший урон", GOOD_SOLO = "Хорош для соло", GOOD_PVP = "Хорош в PvP",
    LESS_TANK = "но слабее как танк", LESS_DPS = "но меньше урона", LESS_SOLO = "но слабее в соло", LESS_PVP = "но слабее в PvP",
    SAY_NO = "Ваш не хуже", TEACHES = "Научит новому", LATER = "приручить с %d уровня", FROM_LEVEL = "с %d уровня",
    CHIP_NEW = "новое", CHIP_OTHER = "для других", CHIP_KNOWN = "изучено", CHIP_LOWER = "есть выше", CHIP_LEARNING = "изучается", LEARN_HOW = "изучается: сражайтесь вместе", CHIP_LACKS = "не умеет", CHIP_YOURS = "вы знаете", CHIP_MAYBE = "не точно",
    TANK = "Танк", DPS = "Урон", SOLO = "Соло", PVP = "PvP",
    DAMAGE = "Урон", ARMOR = "Броня", HEALTH = "Здоровье", SPEED = "Скорость атаки", SEC = "%.1f сек.",
    RANK = "%s %d", NOT_TAMEABLE = "Нельзя приручить",
    TITLE = "PetScore: лучшие питомцы", ALL_LEVELS = "Все уровни", LEVEL = "Уровень %s", COL_BEAST = "Зверь", COL_FAMILY = "Семейство",
    COL_LEVEL = "Уровень", COL_SPEED = "Скорость", COL_ZONE = "Зона", COL_SCORE = "Оценка", EMPTY = "Для вашего уровня пока нет зверей.",
    HINT = "Колесо мыши листает. Наведите на строку для подробностей. При равной оценке выше тот, кто сильнее во всех ролях.",
    HELP = "/petscore - лучшие питомцы; /petscore options - настройки; /petscore tooltip - подсказка вкл/выкл; /petscore target - карточка у цели вкл/выкл (двигать с зажатым Alt); /petscore zone - звери зоны вкл/выкл; /petscore reset - вернуть всё на место; /petscore icons - значки над зверями вкл/выкл; /petscore xp - опыт питомца вкл/выкл; /petscore export - звери, которых нет в базе; /petscore debug - отчёт для автора",
    ON = "вкл", OFF = "выкл", TOOLTIP = "Карточка при наведении", ICONS = "Значки над зверями", DEBUG_TITLE = "PetScore: Ctrl+C, чтобы скопировать", LOADED = "готов. /petscore открывает список.",
    NOTHING_NEW = "нового пока нет: все встреченные звери уже есть в базе.", FOOTER = "Версия %s, данные от %s: %d зверей. Найдено вами: %d",
    YOUR_PET = "Ваш питомец", OTHERS_PET = "питомец охотника", TARGET_CARD = "Карточка у цели", RESET_DONE = "всё вернулось на свои места.",
    UP_TO = "до %d", TEACH_IT = "обучите", SOURCE = "%s, %d ур., %s", ALL_LEARNED = "Знает всё для своего уровня",
    PART_1 = "урон", PART_2 = "живучесть", PART_3 = "умение", PART_4 = "скорость", PART_5 = "атаки",
    ZONE_BETTER = "Лучше вашего питомца", ZONE_BEST = "Лучшие звери здесь", ZONE_CARD = "Звери зоны", ZONE_HINT = "Клик - лучшие питомцы зоны и всей игры. Потяните, чтобы передвинуть", LEVEL_SHORT = "%s ур.",
    TAB_ZONE = "Зона", TAB_GAME = "BIS", GAME_NOTE = "На 60 уровне, со всеми умениями", ZONE_NONE = "Здесь никого лучше вашего питомца", IS_YOURS = "ваш", PLACE_UNKNOWN = "место неизвестно",
    OPT_TARGET = "Карточка с оценкой у рамки цели для зверей и питомцев охотников. Двигается с зажатым Alt.",
    OPT_TOOLTIP = "Карточка над подсказкой, когда вы наводите мышь на зверя.",
    OPT_ICONS = "Иконка умения над зверем, только пока вы его не изучили.",
    OPT_STAR_NAME = "Звезда над лучшими зверями", OPT_STAR = "Отмечает лучших зверей для вашего уровня, даже если они не учат новому.",
    OPT_ZONE = "Кнопка со списком лучших питомцев: в зоне и во всей игре. Её можно перетащить.",
    OPT_XP = "Полоска опыта под рамкой питомца.",
    OPT_SCALE_NAME = "Размер карточки у цели", OPT_SCALE = "Размер карточки рядом с рамкой цели.",
    OPT_LIST_NAME = "Лучшие питомцы", OPT_OPEN = "Открыть", OPT_LIST = "Все звери по ролям.",
    OPT_RESET_NAME = "Расположение", OPT_RESET_DO = "Сбросить", OPT_RESET = "Возвращает карточку у цели и кнопку зоны на место.",
    XP_BAR = "Опыт питомца", XP_TITLE = "Питомец, уровень %d", XP_LEFT = "%s до %d уровня", XP_CAUGHT = "Догнал вас по уровню: опыт пока не идёт",
    RARE = "редкий", ELITE = "элита",
}
local isRu = GetLocale and GetLocale() == "ruRU"
ns.L = setmetatable(isRu and ru or {}, { __index = en })

local families = {
    [1] = { "Wolf", "Волк" }, [2] = { "Cat", "Кошка" }, [3] = { "Spider", "Паук" }, [4] = { "Bear", "Медведь" },
    [5] = { "Boar", "Кабан" }, [6] = { "Crocolisk", "Кроколиск" }, [7] = { "Carrion Bird", "Падальщик" },
    [8] = { "Crab", "Краб" }, [9] = { "Gorilla", "Горилла" }, [11] = { "Raptor", "Ящер" },
    [12] = { "Tallstrider", "Долгоног" }, [20] = { "Scorpid", "Скорпид" }, [21] = { "Turtle", "Черепаха" },
    [24] = { "Bat", "Летучая мышь" }, [25] = { "Hyena", "Гиена" }, [26] = { "Bird of Prey", "Хищная птица" },
    [27] = { "Wind Serpent", "Крылатый змей" }, [319] = { "Fox", "Лиса" },
}
-- The client's own word wins as soon as it has been seen once.
function ns.FamilyName(id)
    local seen = ns.db and ns.db.families and ns.db.families[id]
    local f = families[id]
    return seen or (f and f[isRu and 2 or 1]) or "?"
end
