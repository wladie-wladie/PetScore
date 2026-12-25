import os, pathlib, re
import lupa.lua51 as l
os.chdir(pathlib.Path(__file__).resolve().parent.parent)
def mk(locale='ruRU'):
    L=l.LuaRuntime()
    L.execute(r'''
LOCALE="%s"
SECRET=setmetatable({},{__eq=function() error("secret compare") end,__lt=function() error("secret") end,__concat=function() error("secret") end})
issecretvalue=function(v) return rawequal(v,SECRET) end
GetLocale=function() return LOCALE end
chat={} DEFAULT_CHAT_FRAME={AddMessage=function(_,m) chat[#chat+1]=m end}
SlashCmdList={} UISpecialFrames={} UIParent={} tinsert=table.insert
local W={} W.__index=function(t,k) local v=rawget(W,k); if v then return v end
  if type(k)=="string" and k~="PetScoreIcon" and k~="UnitFrame" and k:match("^[A-Z]") then return function() end end end
frames={}
function W:SetScript(e,f) self.s=self.s or {} self.s[e]=f end
function W:RegisterEvent(e) self.ev=self.ev or {} self.ev[e]=true end
function W:Show() local w=self.shown self.shown=true if not w and self.s and self.s.OnShow then self.s.OnShow(self) end end
function W:Hide() self.shown=false end
function W:IsShown() return self.shown~=false end
function W:SetShown(v) if v then self:Show() else self:Hide() end end
function W:SetText(t) self.text=t end
function W:SetPoint(...) local a={...} self.pt=a end
function W:SetSize(w,h) self.w,self.h=w,h end
function W:SetWidth(w) self.w=w end function W:GetWidth() return self.w end
function W:SetHeight(h) self.h=h end function W:GetHeight() return self.h or 0 end
function W:SetJustifyH(a) self.al=a end function W:SetFontObject(f) self.font=f end
function W:SetTextColor(r,g,b) self.c={r,g,b} end
function W:SetColorTexture(r,g,b,a) self.c={r,g,b,a or 1} self.tex=nil self.g=nil end
function W:SetVertexColor(r,g,b,a) self.v={r,g,b,a or 1} end
function W:SetDrawLayer(_,n) self.layer=n end function W:SetWordWrap(b) self.wrap=b end
function W:GetStringHeight() return MEASURE and MEASURE(self.text,self.w,self.font) or 12 end
function W:GetStringWidth() return MEASURE_W and MEASURE_W(self.text) or 60 end
function W:CreateFontString() return setmetatable({},W) end
function W:CreateTexture() return setmetatable({},W) end
function W:SetTexture(t) self.tex=t self.g=nil end
function W:GetChecked() return self.checked end
function W:SetScale(v) self.scale=v end function W:GetScale() return self.scale or 1 end
OPTS={} BTN={} Settings={VarType={Boolean="b",Number="n"},RegisterVerticalLayoutCategory=function(n) return {GetID=function() return 77 end},{AddInitializer=function(_,i) BTN[#BTN+1]=i end} end,
RegisterAddOnSetting=function(_,v,k,t,ty,n,d) assert(type(n)=="string" and t[k]~=nil,k) local s={k=k,t=t,n=n} function s:SetValueChangedCallback(f) self.f=f end OPTS[k]=s return s end,
CreateCheckbox=function(_,s,tip) assert(type(tip)=="string") end,CreateSliderOptions=function() return {SetLabelFormatter=function(_,_,f) assert(f(80):sub(1,2)=="80") end} end,CreateSlider=function() SLIDER=true end,
RegisterAddOnCategory=function() REG=true end,OpenToCategory=function(i) OPENED=i end}
MinimalSliderWithSteppersMixin={Label={Right=1}} CreateSettingsButtonInitializer=function(n,b,f,t) assert(n and b and t) return f end
STANDARD_TEXT_FONT="std" QuestTitleFont={GetFont=function() return "title",18,"" end}
CreateColor=function(r,g,b,a) return {r,g,b,a} end
CreateFont=function(n) return {n=n,SetFont=function(s,f,z) s.file,s.size=f,z end,SetShadowColor=function() end,SetShadowOffset=function() end} end
function W:CreateMaskTexture() return setmetatable({mask=true},W) end
function W:SetGradient(_,a,b) self.g={a,b} end
CreateFrame=function(ty,name) local f=setmetatable({ty=ty,name=name},W) frames[#frames+1]=f if name then _G[name]=f end return f end
GameTooltip=setmetatable({lines={}},W)
function GameTooltip:AddLine(t) assert(type(t)=="string") self.lines[#self.lines+1]=t end
function GameTooltip:GetUnit() return "x",self.unit end
Enum={TooltipDataType={Unit=2},SpellBookSpellBank={Pet=1}}
TooltipDataProcessor={AddTooltipPostCall=function(_,f) hook=f end}
C_Timer={After=function(_,f) f() end}
units={player={level=30,class="HUNTER",player=true}}
local function u(k) return function(x) local t=units[x] return t and t[k] end end
UnitExists=function(x) return units[x]~=nil end UnitIsPlayer=u"player" UnitPlayerControlled=u"controlled" UnitLevel=u"level"
UnitClass=function(x) return "Охотник",units[x] and units[x].class end
UnitCreatureID=u"id" UnitGUID=u"guid" UnitAttackSpeed=u"speed"
UnitCreatureFamily=function(x) local t=units[x] if t then return t.fname,t.fam end end
IsShiftKeyDown=function() return SHIFT end
playerSpells={} IsPlayerSpell=function(i) return playerSpells[i] or false end
pets={} C_SpellBook={HasPetSpells=function() return #pets end,GetSpellBookItemInfo=function(i) return {spellID=pets[i]} end}
C_Spell={GetSpellName=function(i) return "Закл"..i end,GetSpellDescription=function(i) return "Описание "..i end,GetSpellTexture=function() return 1 end}
C_Map={GetBestMapForUnit=function() return 1429 end,GetMapInfo=function(i) return {name="Зона"..i} end}
C_TooltipInfo={GetHyperlink=function() return {lines={{leftText="Зверь"}}} end}
C_NamePlate={GetNamePlateForUnit=function(x) plates=plates or {} plates[x]=plates[x] or setmetatable({namePlateUnitToken=x},W) return plates[x] end,GetNamePlates=function() local t={} for _,p in pairs(plates or {}) do t[#t+1]=p end return t end}
UnitIsUnit=function(a,b) return units[a]~=nil and units[a]==units[b] end UnitFactionGroup=function() return FACTION end UnitIsDead=u"dead" IsAltKeyDown=function() return ALT end UnitName=u"name" UnitClassification=function() return "normal" end UnitCanAttack=function(_,x) return units[x]~=nil and not units[x].friend end PetFrame=nil GetPetExperience=function() return XPC,XPN end GetTime=function() return NOW or 0 end
GetBuildInfo=function() return "1.60.1","71427","d",16001 end IsInInstance=function() return false,"none" end
'''%locale)
    ns=L.table(); load=L.eval('function(s,n,ns) assert(loadstring(s,n))("PetScore",ns) end')
    for line in open('PetScore.toc'):
        if line.strip().endswith('.lua'): load(open(line.strip()).read(),line.strip(),ns)
    return L,ns
L,ns=mk(); X=L.execute; ev=lambda *a: ns.frame.s.OnEvent(ns.frame,*a)
def err():
    assert ns.lastError is None, ns.lastError
X('units.pet={level=30,fname="Волк",fam=1,controlled=true} pets={17256}')
ev('PLAYER_LOGIN'); err()
ns.db.target=False; ns.UpdateTarget() # first the card on the tooltip alone
def shown():
    c=L.eval('PetScoreCard'); up=c is not None and c.shown
    return list(L.eval('GameTooltip.lines').values())+([x.text for x in c.pool.str.values() if x.shown] if up else [])
def tip(d,shift=False):
    X(f'units.target={d} GameTooltip.lines={{}} GameTooltip.unit="target" SHIFT={"true" if shift else "false"} hook(GameTooltip)'); err()
    return shown()
print('\n'.join(tip('{id=3825,level=25,fname="Волк",fam=1,speed=2}',True)));print()
X('playerSpells[17264]=true'); ev('SPELLS_CHANGED')
print('after learning Bite4:','\n'.join(tip('{id=3825,level=25,fname="Волк",fam=1,speed=2}',True)));print()
assert tip('{id=SECRET,guid=SECRET,level=SECRET,fname=SECRET,fam=SECRET,speed=SECRET}')==[]
assert tip('{player=true,class="DRUID"}')==[] and tip('{id=99,level=3}')==[]
print(tip('{guid="Creature-0-1-2-3-2850-000",level=37,fam=2,fname="Кошка"}'))
b=tip('{id=3825,level=25,fname="Волк",fam=1,speed=2}'); assert 'новое' in b and 'Закл17257 4' in b
assert tip('{id=99,level=3}')==[], 'the card goes when the tooltip changes'
print('blocked',tip('{id=199,level=5,fam=3,fname="Паук"}'))
X('units.nameplate1={id=5286,level=41} units.nameplate2={id=1923,level=17,fam=1,fname="Волк"} units.nameplate3={id=2349,level=25,fam=3,fname="Паук"} units.player.level=60')
for i in (1,2,3): ev('NAME_PLATE_UNIT_ADDED',f'nameplate{i}'); err()
sh=lambda i:L.eval(f'plates and plates.nameplate{i} and plates.nameplate{i}.PetScoreIcon and plates.nameplate{i}.PetScoreIcon.shown')
print('icons Bite6/Bite3(lower)/n3:',sh(1),sh(2),sh(3)); assert sh(1) and not sh(2)
ev('NAME_PLATE_UNIT_REMOVED','nameplate1'); assert not sh(1)
X('SlashCmdList.PETSCORE("")'); err()
w=L.eval('PetScoreWindow'); r=w.rows[1]; print([c.text for c in r.cells.values()]); X('GameTooltip.lines={} '); r.s.OnEnter(r); assert L.eval('PetScoreCard').shown; r.s.OnLeave(r); assert not L.eval('PetScoreCard').shown
for i in range(1,5): w.tabs[i].s.OnClick()
w.s.OnMouseWheel(None,-500); w.s.OnMouseWheel(None,500); err()
print(L.globals().SlashCmdList.PETSCORE('debug')); print(L.eval('PetScoreReport').box.text)
for lvl in (10,30,60):
    for i,ro in enumerate(['TANK','DPS','SOLO','PVP'],1):
        f={}
        for e in ns.List(i,lvl,False).values():
            f.setdefault(ns.FamilyName(e.beast[2]),(e.score,e.beast[1]))
        print(lvl,ro,'; '.join(f'{k} {v[0]}' for k,v in f.items()))
print('n60',len(list(ns.List(1,60,False).values())))
L2,n2=mk('enUS'); L2.execute('units.player.class="MAGE"'); n2.frame.s.OnEvent(n2.frame,'PLAYER_LOGIN'); L2.execute('units.target={id=2850,level=37,fam=2,fname="Cat"} GameTooltip.unit="target" hook(GameTooltip) assert(#GameTooltip.lines==0) SlashCmdList.PETSCORE("")'); assert n2.lastError is None
# target card: stays without hovering, for beasts and pets of other hunters
T=lambda:L.eval('PetScoreTargetCard'); tt=lambda:[x.text for x in T().pool.str.values() if x.shown]
ns.db.target=True
X('units.player.level=30 units.pet={level=30,fname="Волк",fam=1,controlled=true} pets={17256} SHIFT=false'); ev('UNIT_PET','player')
X('units.target={id=2384,level=23,fam=2,fname="Кошка",speed=1.2}'); ev('PLAYER_TARGET_CHANGED'); err(); assert T().shown and 'Лучший в PvP' in tt()
X('GameTooltip.lines={} GameTooltip.unit="target" hook(GameTooltip)'); assert not L.eval('PetScoreCard').shown, 'no second card for the target'
X('units.target={level=40,fam=11,fname="Ящер",speed=1.739,controlled=true}'); ev('PLAYER_TARGET_CHANGED'); err(); print('чужой:',tt()); assert T().shown and T().data.speed is None
X('units.target={level=40,fam=11,fname="Ящер",speed=1.3,controlled=true}'); ev('PLAYER_TARGET_CHANGED'); assert abs(T().data.speed-1.3)<1e-9
X('units.mouseover={level=20,fam=4,fname="Медведь",speed=2,controlled=true} GameTooltip.unit="mouseover" hook(GameTooltip)'); err(); assert L.eval('PetScoreCard').shown, 'hover works for pets too'
X('units.target=units.pet'); ev('PLAYER_TARGET_CHANGED'); err(); print('свой:',tt()); assert 'Ваш питомец' in tt()
for bad in ('{level=9,fam=15,fname="Охотник Скверны",controlled=true}','{player=true,class="MAGE"}','{id=2384,level=23,fam=2,dead=true}','{id=SECRET,guid=SECRET,fam=SECRET,fname=SECRET,level=SECRET}','nil'):
    X('units.target='+bad); ev('PLAYER_TARGET_CHANGED'); err(); assert not T().shown, bad
X('units.target={id=2384,level=23,fam=2} SlashCmdList.PETSCORE("target")'); assert not T().shown; X('SlashCmdList.PETSCORE("target") SlashCmdList.PETSCORE("reset")'); assert T().shown
X('units.target={id=3225,level=8,fam=5,fname="Кабан"} units.pet={level=30,fam=5,fname="Кабан",controlled=true} pets={17253}'); ev('UNIT_PET','player'); err(); print(tt()); assert 'Научит новому' in tt()
X('units.nameplate9={level=9,fam=1,controlled=true}'); ev('NAME_PLATE_UNIT_ADDED','nameplate9'); err(); assert not sh(9)
ev('MODIFIER_STATE_CHANGED'); err(); X('units.mouseover=nil')
# the own pet is rated by what it knows
X('PetFrame=nil units.player.level=17 units.pet={level=17,fam=11,fname="Ящер",controlled=true} pets={2649,17255} units.target=units.pet PetScoreCharDB.known={}'); ns.char.known=L.table(); X('playerSpells={}'); ev('UNIT_PET','player'); err()
now=list(ns.Scores(11,2,17,ns.pet).values()); full=list(ns.Scores(11,2,17).values()); print('raptor',now,full,tt()); assert now[1]<full[1]==100 and now[1]<95
home={1426,1429,1432,1433,1436,1438,1439}
X('FACTION="Horde"'); a={m.spell:ns.beasts[m['from']] for m in ns.Missing().values()}; print({k:(v[1],v[3],list(v[7].values())) for k,v in a.items()}); assert a[1265065][7][1]==1413 and a[17256][7][1] not in home
X('pets={2649,17256,16829,1265065}'); ev('UNIT_PET','player'); err(); print(tt()); assert list(ns.Scores(11,2,17,ns.pet).values())==full and 'Знает всё для своего уровня' in tt()
X('SHIFT=true'); ev('MODIFIER_STATE_CHANGED'); err(); print([q for q in tt() if 'умение' in q]); assert 'урон 81, умение 7, атаки 12' in tt(); X('SHIFT=false pets={}'); ev('UNIT_PET','player'); err(); assert '100' in tt(), 'unreadable spellbook falls back to the potential'
# a family ability the beast lacks is not shown as its own
X('FACTION="Horde" units.player.level=19 units.target={id=1778,level=12,fam=4,fname="Медведь",speed=2}'); ev('PLAYER_TARGET_CHANGED'); err(); print('bear',tt()); assert 'не умеет' in tt()
X('playerSpells[%d]=true' % [r[4] for r in ns.ranks.values() if r[1]=='swipe' and r[2]==1][0]); ev('SPELLS_CHANGED'); err(); assert 'вы знаете' in tt() and 'обучите' not in tt() and 'не умеет' not in tt()
X('units.player.level=20 units.target={id=2351,level=22,fam=4,fname="Медведь",speed=2} units.nameplate8=units.target'); ev('PLAYER_TARGET_CHANGED'); ev('NAME_PLATE_UNIT_ADDED','nameplate8'); err(); print('22:',tt()); assert 'приручить с 22 уровня' in tt() and 'Лучший танк' not in tt() and not sh(8)
X('units.target.level=20'); ev('PLAYER_TARGET_CHANGED'); ev('NAME_PLATE_UNIT_ADDED','nameplate8'); assert 'Лучший танк' in tt() and sh(8)
X('units.nameplate8=nil units.player.level=19')
X('units.target={level=19,fam=4,fname="Медведь",speed=2,controlled=true} playerSpells={}'); ns.char.known=L.table(); ev('SPELLS_CHANGED'); ev('PLAYER_TARGET_CHANGED'); err(); assert 'не точно' in tt()
X('units.target=nil'); ev('PLAYER_TARGET_CHANGED')
m=ns.Teacher([i for i,r in ns.ranks.items() if r[1]=='swipe' and r[2]==1][0],19); print('swipe 1 teacher',m,list(ns.beasts[m].values())[:4],list(ns.beasts[m][7].values()),dict(ns.spots[m]))
# tame a beast, learn from it: every other beast has to follow
X('units.player.level=19 units.pet=nil pets={} playerSpells={}'); ns.char.known=L.table(); ev('UNIT_PET','player')
X('units.nameplate5={id=1797,level=12,fam=4,fname="Медведь"} units.target={id=1797,level=12,fam=4,fname="Медведь"}'); ev('NAME_PLATE_UNIT_ADDED','nameplate5'); ev('PLAYER_TARGET_CHANGED'); err()
sw=1264494; ic=lambda:bool(sh(5) and L.eval('plates.nameplate5.PetScoreIcon.icon.shown')); assert ic() and 'новое' in tt() or 'для других' in tt()
X('units.pet={level=12,fam=4,fname="Медведь",controlled=true} pets={2649,1264494}'); ev('UNIT_PET','player'); err(); assert not ic() and 'изучается' in tt(), tt()
X('units.target=units.pet'); ev('PLAYER_TARGET_CHANGED'); err(); print('own learning',tt()); assert 'изучается: сражайтесь вместе' in tt()
X('units.target={id=1797,level=12,fam=4,fname="Медведь"}'); ev('PLAYER_TARGET_CHANGED'); ev('CHAT_MSG_SYSTEM','Вы выучили: |cff71d5ff|Hspell:1264727:0|h[Размах]|h|r.'); err(); assert ns.char.known[sw] and 'изучается' not in tt() and not ic()
X('units.pet={level=12,fam=2,fname="Кошка",controlled=true} pets={2649}'); ev('UNIT_PET','player'); assert not ic(), 'learned stays learned with another pet'
# a burst: the late event wins, nothing is lost
X('local q={} Q=q C_Timer.After=function(d,f) q[#q+1]={d,f} end'); ev('SPELLS_CHANGED'); X('playerSpells[17255+0]=true playerSpells[17263]=true'); ev('SPELLS_CHANGED'); X('for _,x in ipairs(Q) do x[2]() end C_Timer.After=function(_,f) f() end'); err(); assert ns.char.known[17256]
X('units.nameplate5=nil units.target=nil'); ev('NAME_PLATE_UNIT_REMOVED','nameplate5'); ev('PLAYER_TARGET_CHANGED')
# zone list: beasts of the map that beat the pet, rare ones included
X('''MAP=1413 C_Map.GetBestMapForUnit=function() return MAP end C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .5,.4 end} end
hooksecurefunc=function(t,k,f) local o=t[k] t[k]=function(...) o(...) f(...) end end
WorldMapFrame=CreateFrame("Frame","WorldMapFrame") WorldMapFrame.shown=false local cv=CreateFrame("Frame") cv.w,cv.h=1000,667
function WorldMapFrame:HookScript(e,f) self:SetScript(e,f) end function WorldMapFrame:OnMapChanged() end function WorldMapFrame:GetCanvas() return cv end function WorldMapFrame:GetMapID() return MAPOPEN end function WorldMapFrame:GetCanvasScale() return 1 end
OpenWorldMap=function(m) MAPOPEN=m WorldMapFrame:Show() WorldMapFrame:OnMapChanged() end
TomTom={AddWaypoint=function(_,m,x,y,o) WAY={m,x,y,o.title} return 7 end,RemoveWaypoint=function(_,u) GONE=u end}''')
X('SHIFT=false units.player.level=17 units.pet={level=17,fam=5,fname="Кабан",controlled=true} pets={17253}'); ev('ZONE_CHANGED_NEW_AREA'); ev('UNIT_PET','player'); err()
for m,pf in ((1413,5),(1413,11),(1421,11)):
    lst=ns.Better(m,17,L.table(family=pf,speed=2),5)[0]; print(m,pf,[(g.beast[1],g.beast[3],g.rare,g.role,g.value,ns.spots[g.id][m][:6]) for g in lst.values()])
    assert all(g.value>=5 and g.beast[3]<=17 for g in lst.values())
zc=L.eval('PetScoreZoneCard'); zt=lambda:[x.text for x in zc.pool.str.values() if x.shown]; assert L.eval('PetScoreZoneButton').shown and not zc.shown, 'closed until clicked'
zb=L.eval('PetScoreZoneButton'); zb.s.OnClick(zb); assert zc.shown; zb.s.OnClick(zb); assert not zc.shown; X('MAP=1421'); ev('ZONE_CHANGED_NEW_AREA'); assert not zc.shown; X('MAP=1413'); ev('ZONE_CHANGED_NEW_AREA'); err(); assert not zc.shown; zb.s.OnClick(zb); assert zc.shown
X('UIParent={GetWidth=function() return 1600 end,GetHeight=function() return 900 end} BX,BY=1500,800 function PetScoreZoneButton:GetCenter() return BX,BY end function PetScoreZoneButton:GetLeft() return BX-15 end function PetScoreZoneButton:GetTop() return BY+15 end')
zb.s.OnDragStart(zb)
for bx,by,mine,to in ((1500,800,'TOPRIGHT','TOPLEFT'),(20,800,'TOPLEFT','TOPRIGHT'),(20,20,'BOTTOMLEFT','BOTTOMRIGHT'),(1590,20,'BOTTOMRIGHT','BOTTOMLEFT')):
    X(f'BX,BY={bx},{by}'); zb.s.OnUpdate(zb); assert (zc.pt[1],zc.pt[3])==(mine,to), (bx,by,zc.pt[1])
zb.s.OnDragStop(zb); err(); assert zb.s.OnUpdate is None and list(ns.db.zonePos.values())==[1575,35]
X('SlashCmdList.PETSCORE("reset")'); assert ns.db.zonePos is None
rows=[f for f in L.eval('frames').values() if f.g and f.ty=='Button']; rows[0].s.OnEnter(rows[0]); err(); assert L.eval('PetScoreCard').shown; rows[0].s.OnLeave(rows[0]); rows[0].s.OnClick(rows[0]); err(); print('way',list(L.eval('WAY').values()))
vis=lambda:[f for f in L.eval('frames').values() if f.g and f.ty=='Frame' and f.shown]; assert vis() and all(f.g.id==rows[0].g.id for f in vis()), 'only places of the picked beast'
for lv in (17,60):
    top={(r,g.beast[2]):g for r in (1,2,3,4) for g in ns.BestInGame(r,lv,5).values()}
    assert top[1,4].beast[1]==top[3,4].beast[1]=='Mystmane' and top[2,2].beast[5]==1, 'equal in the role: the stronger overall, at any level'
X('MAPOPEN=1411 WorldMapFrame:OnMapChanged()'); assert not vis(), 'no pins on other maps'
X('WorldMapFrame:Hide() WorldMapFrame.s.OnHide() MAPOPEN=1413 WorldMapFrame:Show()'); assert 1<=len(vis())<=5, 'one pin per beast'
X('MAP=nil'); ev('ZONE_CHANGED_NEW_AREA'); err(); assert L.eval('PetScoreZoneButton').shown and L.eval('PetScoreZoneButton').count.text==''
X('WorldMapFrame:Hide() WorldMapFrame.s.OnHide()')
# best of the whole game: opens by itself where the zone has nothing, one family per row
if zc.shown: zb.s.OnClick(zb)
zb.s.OnClick(zb); err(); assert zc.shown and 'BIS' in zt()
for r in (1,2,3,4):
    t=zc.roles[r]; t.s.OnClick(t); err(); gl=[g for g in ns.BestInGame(r,17,5).values()]; print(ns.ROLES[r],zt())
    assert len(gl)==5 and gl[0].score==100 and len({g.beast[2] for g in gl})==5 and [g.score for g in gl]==sorted([g.score for g in gl],reverse=True)
    assert len([f for f in L.eval('frames').values() if f.g and f.ty=='Button' and f.shown])==5
g=[f for f in L.eval('frames').values() if f.g and f.ty=='Button' and f.shown][2]; g.s.OnEnter(g); g.s.OnLeave(g); g.s.OnClick(g); err()
assert L.eval('MAPOPEN')==g.g.map and L.eval('WAY')[1]==g.g.map and vis() and all(f.g.id==g.g.id for f in vis())
X('WorldMapFrame:Hide() WorldMapFrame.s.OnHide()'); t=zc.tabs[1]; t.s.OnClick(t); err(); assert 'Здесь никого лучше вашего питомца' in zt() and not zc.roles[1].shown; zb.s.OnClick(zb)
X('MAP=1413 SlashCmdList.PETSCORE("zone")'); assert not L.eval('PetScoreZoneButton').shown; X('SlashCmdList.PETSCORE("zone")'); assert L.eval('PetScoreZoneButton').shown; err()
# above beasts: only what is not learned; the star only if switched on
X('units.player.level=30 units.pet=nil playerSpells={} units.nameplate6={id=5286+0,level=25,fam=1} units.nameplate6={id=2384,level=23,fam=2,fname="Кошка"}'); teach=[i for i in ns.beasts[2384][8].values()]; assert teach
ns.char.known=L.table(); ev('UNIT_PET','player'); ev('NAME_PLATE_UNIT_ADDED','nameplate6'); err(); assert sh(6) and not L.eval('plates.nameplate6.PetScoreIcon.star.shown')
for i in teach: ns.char.known[i]=True
ev('SPELLS_CHANGED'); assert not sh(6), 'learned: nothing above the beast'
ns.db.star=True; ns.RefreshIcons(); assert sh(6) and L.eval('plates.nameplate6.PetScoreIcon.star.shown'); ns.db.star=False; ns.RefreshIcons(); assert not sh(6)
X('units.nameplate6=nil'); ev('NAME_PLATE_UNIT_REMOVED','nameplate6')
# settings panel
assert L.eval('REG and SLIDER and #BTN==2') and len(list(L.eval('OPTS')))==7
def setv(k,v): X(f'OPTS.{k}.t.{k}={v} OPTS.{k}.f()'); err()
setv('zone','false'); assert not L.eval('PetScoreZoneButton').shown; setv('zone','true'); assert L.eval('PetScoreZoneButton').shown
X('units.target={id=2384,level=15,fam=2,fname="Кошка",speed=1.2}'); ev('PLAYER_TARGET_CHANGED'); assert T().shown; setv('target','false'); assert not T().shown; setv('target','true'); assert T().shown
ns.db.targetPos=L.table(800,400); setv('scale','100'); assert T().scale==1 and [round(v) for v in ns.db.targetPos.values()]==[640,320]; X('BTN[2]()'); assert ns.db.targetPos is None; setv('scale','80')
setv('icons','false'); setv('icons','true'); setv('xp','false'); setv('xp','true'); setv('tooltip','true')
X('SlashCmdList.PETSCORE("options")'); assert L.eval('OPENED')==77; X('units.target=nil'); ev('PLAYER_TARGET_CHANGED'); err()
X('C_Map.GetBestMapForUnit=function() return 1429 end')
# experience bar
X('PetFrame=CreateFrame("Frame","PetFrame") function PetFrame:SetValue() end PXP=nil XPC,XPN=300,1200 units.player.level=16 units.pet={level=8,fam=5,fname="Кабан",controlled=true}')
X('local o=CreateFrame CreateFrame=function(a,b,...) local f=o(a,b,...) if a=="StatusBar" then f.SetValue=function(s,v) s.val=v end end return f end')
ev('UNIT_PET','player'); err(); xb=lambda k:L.eval('PetScoreXPBar.'+k)
assert xb('shown') and xb('val')==.25
X('XPC=600'); ev('UNIT_PET_EXPERIENCE','pet'); assert xb('val')==.5
X('XPC=SECRET XPN=SECRET'); ev('UNIT_PET_EXPERIENCE','pet'); err(); assert xb('shown') and xb('val')==.5, 'hidden values keep the last state'
X('XPC,XPN=600,1200 GameTooltip.lines={} PetScoreXPBar.s.OnEnter(PetScoreXPBar)'); print(list(L.eval('GameTooltip.lines').values()))
X('units.pet.level=16'); ev('UNIT_LEVEL','pet'); assert xb('val')==1
X('SlashCmdList.PETSCORE("xp")'); assert not xb('shown'); X('SlashCmdList.PETSCORE("xp")'); assert xb('shown')
X('units.pet=nil'); ev('UNIT_PET','player'); err(); assert not xb('shown')
# learning from play
X('units.player.level=20 units.target={id=999001,level=19,fam=2,fname="Кошка",name="Новый зверь",speed=1.49}'); ev('PLAYER_TARGET_CHANGED'); err()
b=ns.beasts[999001]; assert b and b[5]==1.5 and b[3]==19, 'unknown beast is learned'
X('units.pet=nil units.target={id=999002,level=18,fam=25,fname="Гиена",name="Гиена Х"} NOW=100'); ev('UNIT_SPELLCAST_CHANNEL_START','player',None,1515); err()
X('NOW=115 units.pet={level=18,fam=25,fname="Гиена",controlled=true} pets={17256,1263102}'); ev('UNIT_PET','player'); err()
b=ns.beasts[999002]; assert b and b[5]==1.5 and list(b[8].values())==[17256], 'tame is learned'
X('pets={17256,1263102,17257}'); ev('UNIT_PET','player'); assert len(list(ns.beasts[999002][8].values()))==1, 'later training is not a tame'
X('units.target={id=999003,level=9,fam=1,fname="Волк",name="Друг",friend=true} hook(GameTooltip)'); assert ns.beasts[999003] is None
x=ns.Export(); print(x); assert len(x.splitlines())==3 and all(len(q.split(';'))==10 for q in x.splitlines()[1:])
# saved finds survive a relogin, and vanish once the data has them
X('PetScoreDB_=PetScoreDB'); L3,n3=mk(); L3.execute('PetScoreDB={seen={[999002]={name="H",family=25,min=18,max=18,speed=1.5,tamed=true,ranks={17256}},[2850]={name="B",family=2,min=37,max=37,speed=1,tamed=true}}}'); n3.frame.s.OnEvent(n3.frame,'PLAYER_LOGIN')
assert n3.lastError is None, n3.lastError
assert n3.beasts[999002] and L3.eval('PetScoreDB.seen[999002]~=nil and PetScoreDB.seen[2850]==nil')
toc=open('PetScore.toc').read(); assert re.search(r'## Version: (.*)',toc)[1].strip()==ns.VERSION
print('OK')
