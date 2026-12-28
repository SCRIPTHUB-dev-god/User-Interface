--[[
   ___ _                  _
  / __(_)_ __ ___   _   _(_)
 / _\ | | '__/ _ \ | | | | |
/ /   | | | |  __/ | |_| | |
\/    |_|_|  \___|  \__,_|_|
    fire ui library open source
]]

local core = {}
core.Players = game:GetService("Players")
core.LocalPlayer = core.Players.LocalPlayer
core.PlayerGui = core.LocalPlayer:WaitForChild("PlayerGui")
core.UIS = game:GetService("UserInputService")
core.TweenService = game:GetService("TweenService")
core.HttpService = game:GetService("HttpService")
core.RunService = game:GetService("RunService")
core.Lighting = game:GetService("Lighting")
for _, oldName in ipairs({"PremiumMobileGui", "PremiumHub", "Fire_ui", "Fireui"}) do
    local oldGui = core.PlayerGui:FindFirstChild(oldName)
    if oldGui then oldGui:Destroy() end
end

local library = {}
library.CurrentTheme = nil
core.serviceNames =
{"Players","Workspace","ReplicatedStorage","ServerStorage","ServerScriptService","StarterGui","StarterPack","StarterPlayer","StarterCharacterScripts","StarterPlayerScripts","ReplicatedFirst","Lighting","SoundService","TweenService","UserInputService","RunService","HttpService","ContextActionService","GuiService","MarketplaceService","DataStoreService","TeleportService","PathfindingService","CollectionService","Debris","Teams","Chat","TextService","TextChatService","BadgeService","GroupService","InsertService","AssetService","AvatarEditorService","SocialService","NotificationService","LocalizationService","TestService","AnalyticsService","MemoryStoreService","MessagingService","PolicyService","FriendService","GamepadService","HapticService","VRService","VoiceChatService","ContentProvider","CoreGui","LogService","Selection","ChangeHistoryService","PluginGuiService","ScriptService","Stats","UserService","VirtualInputManager","KeyboardService","PhysicsService","MaterialService","AdService","BrowserService","StarterPlayerScripts","StarterCharacterScripts"}

core.levenshtein = function(a, b)
    local lenA = #a
    local lenB = #b
    if lenA == 0 then return lenB end
    if lenB == 0 then return lenA end
    local matrix = {}
    for i = 0, lenA do matrix[i] = {[0] = i} end
    for j = 0, lenB do matrix[0][j] = j end
    for i = 1, lenA do
        for j = 1, lenB do
            local cost = 1
            if a:sub(i, i) == b:sub(j, j) then cost = 0 end
            matrix[i][j] = math.min(matrix[i - 1][j] + 1, matrix[i][j - 1] + 1, matrix[i - 1][j - 1] + cost)
        end
    end

    return matrix[lenA][lenB]
end

core.reviseServiceName = function(input)
    if type(input) ~= "string" then return input end
    local trimmed = input:gsub("^%s+", ""):gsub("%s+$", "")
    if trimmed == "" then return trimmed end
    local lower = trimmed:lower():gsub("[%s_%-]", "")
    for _, name in ipairs(core.serviceNames) do
        if name:lower() == lower then return name end
    end

    local bestName = nil
    local bestDist = 999
    for _, name in ipairs(core.serviceNames) do
        local dist = core.levenshtein(lower, name:lower())
        if dist < bestDist then bestDist = dist bestName = name end
    end

    local limit = 3
    if #lower > 10 then limit = 4 end
    if bestDist <= limit then return bestName end
    return trimmed
end

function SetService(name)
    local fixed = core.reviseServiceName(name)
    local ok, svc = pcall(function() return game:GetService(fixed) end)
    if ok then return svc end
    local ok2, svc2 = pcall(function() return game:GetService(name) end)
    if ok2 then return svc2 end
    return nil
end

library.SetService = SetService
library.ReviseServiceName = core.reviseServiceName
library.Flags = {}
library._autoSavePath = ""
library._autoSaveEnabled = false
library._fileVersion = 1
library._loadedFlags = {}
library._flagApplies = {}
core.fixFileName = function(name)
    if not name or name == "" then
        return "Fireui_AutoSave.json"
    end

    name = tostring(name):gsub("^%s+", ""):gsub("%s+$", "")
    if not name:lower():match("%.json$") then
        name = name .. ".json"
    end

    return name
end

core.getFullPath = function(fileName)
    fileName = core.fixFileName(fileName)
    if not fileName:find("/") and not fileName:find("\\") then
        fileName = "Fireui/" .. fileName
    end

    return fileName
end

core.ensureFolder = function(path)
    if makefolder then
        local folder = path:match("(.+)/[^/]+$")
        if folder and isfolder then
            if not isfolder(folder) then
                pcall(makefolder, folder)
            end
        end
    end
end

core.saveConfig = function(fullPath)
    if not writefile then return false end
    if not fullPath or fullPath == "" then fullPath = library._autoSavePath end
    if not fullPath or fullPath == "" then return false end
    core.ensureFolder(fullPath)
    local ok, encoded = pcall(function() return core.HttpService:JSONEncode(library.Flags) end)
    if ok then pcall(writefile, fullPath, encoded) return true end
    return false
end

core.loadConfig = function(fullPath)
    if not isfile or not readfile then return false end
    if not fullPath or fullPath == "" then fullPath = library._autoSavePath end
    if not isfile(fullPath) then return false end
    local ok, content = pcall(readfile, fullPath)
    if not ok then return false end
    local ok2, decoded = pcall(core.HttpService.JSONDecode, core.HttpService, content)
    if ok2 and type(decoded) == "table" then
        for k,v in pairs(decoded) do library.Flags[k] = v library._loadedFlags[k] = true end
        for k,v in pairs(decoded) do if library._flagApplies[k] then pcall(library._flagApplies[k], v) end end
        return true
    end

    return false
end

core.onFlagChanged = function(flag, newVal)
    if flag then
        if typeof(newVal) == "Color3" then
            library.Flags[flag] = {r=newVal.R, g=newVal.G, b=newVal.B, __type="Color3"}
        else
            library.Flags[flag] = newVal
        end

        if library._autoSaveEnabled and library._autoSavePath ~= "" then core.saveConfig(library._autoSavePath) end
    end
end

core.iconMap = {["a-arrow-down"] = "rbxassetid://92867583610071", ["a-arrow-up"] = "rbxassetid://132318504999733", ["a-large-small"] =
"rbxassetid://111491496660216", ["accessibility"] = "rbxassetid://114029945302017", ["activity"] = "rbxassetid://94212016861936", ["air-vent"] =
"rbxassetid://81517226012329", ["airplay"] = "rbxassetid://115020759309179", ["alarm-clock"] = "rbxassetid://126259032907535", ["alarm-clock-check"] =
"rbxassetid://76437352099157", ["alarm-clock-minus"] = "rbxassetid://77364179863205", ["alarm-clock-off"] = "rbxassetid://97904885874823", ["alarm-clock-plus"]
= "rbxassetid://80468822979214", ["alarm-smoke"] = "rbxassetid://96965448419685", ["album"] = "rbxassetid://127358331163602", ["align-center-horizontal"] =
"rbxassetid://81570549209434", ["align-center-vertical"] = "rbxassetid://118470463752466", ["align-end-horizontal"] = "rbxassetid://139502909745427",
["align-end-vertical"] = "rbxassetid://96528869059554", ["align-horizontal-distribute-center"] = "rbxassetid://97220086126656",
["align-horizontal-distribute-end"] = "rbxassetid://106128590702022", ["align-horizontal-distribute-start"] = "rbxassetid://76074660002997",
["align-horizontal-justify-center"] = "rbxassetid://75732302772427", ["align-horizontal-justify-end"] = "rbxassetid://129167626402283",
["align-horizontal-justify-start"] = "rbxassetid://130161830325281", ["align-horizontal-space-around"] = "rbxassetid://91646106782950",
["align-horizontal-space-between"] = "rbxassetid://103886093046990", ["align-start-horizontal"] = "rbxassetid://125674804697729", ["align-start-vertical"] =
"rbxassetid://105020230154823", ["align-vertical-distribute-center"] = "rbxassetid://93791183635525", ["align-vertical-distribute-end"] =
"rbxassetid://139354223511433", ["align-vertical-distribute-start"] = "rbxassetid://74961997822126", ["align-vertical-justify-center"] =
"rbxassetid://134754696166569", ["align-vertical-justify-end"] = "rbxassetid://92569381441969", ["align-vertical-justify-start"] =
"rbxassetid://99692844572718", ["align-vertical-space-around"] = "rbxassetid://96206012459190", ["align-vertical-space-between"] =
"rbxassetid://124998077349706", ["ambulance"] = "rbxassetid://78599995190651", ["ampersand"] = "rbxassetid://75272915739209", ["ampersands"] =
"rbxassetid://126947193455996", ["amphora"] = "rbxassetid://137370389604364", ["anchor"] = "rbxassetid://92181172123618", ["angry"] =
"rbxassetid://74237056000103", ["annoyed"] = "rbxassetid://80064369052011", ["antenna"] = "rbxassetid://99628923540956", ["anvil"] =
"rbxassetid://100203029845919", ["aperture"] = "rbxassetid://83396154449972", ["app-window"] = "rbxassetid://93142176757189", ["app-window-mac"] =
"rbxassetid://79587216113811", ["apple"] = "rbxassetid://104349242902442", ["archive"] = "rbxassetid://122180020814574", ["archive-restore"] =
"rbxassetid://78956681942188", ["archive-x"] = "rbxassetid://75830115088395", ["armchair"] = "rbxassetid://105384358373973", ["arrow-big-down"] =
"rbxassetid://81081164158885", ["arrow-big-down-dash"] = "rbxassetid://137987229582002", ["arrow-big-left"] = "rbxassetid://85973092492641",
["arrow-big-left-dash"] = "rbxassetid://97827621354677", ["arrow-big-right"] = "rbxassetid://82960676755590", ["arrow-big-right-dash"] =
"rbxassetid://117825834972403", ["arrow-big-up"] = "rbxassetid://93136954756149", ["arrow-big-up-dash"] = "rbxassetid://99260194327483", ["arrow-down"] =
"rbxassetid://98764963621439", ["arrow-down-0-1"] = "rbxassetid://120961896217875", ["arrow-down-1-0"] = "rbxassetid://93474255891850", ["arrow-down-a-z"] =
"rbxassetid://99554596207900", ["arrow-down-from-line"] = "rbxassetid://132045845807798", ["arrow-down-left"] = "rbxassetid://102899325237364",
["arrow-down-narrow-wide"] = "rbxassetid://129105261655061", ["arrow-down-right"] = "rbxassetid://123109928624974", ["arrow-down-to-dot"] =
"rbxassetid://101675355931221", ["arrow-down-to-line"] = "rbxassetid://87050478931254", ["arrow-down-up"] = "rbxassetid://85780258549577",
["arrow-down-wide-narrow"] = "rbxassetid://88461733425991", ["arrow-down-z-a"] = "rbxassetid://76115279362232", ["arrow-left"] = "rbxassetid://102531941843733",
 ["arrow-left-from-line"] = "rbxassetid://87857914437603", ["arrow-left-right"] = "rbxassetid://131324733048447", ["arrow-left-to-line"] =
"rbxassetid://118645136026970", ["arrow-right"] = "rbxassetid://113692007244654", ["arrow-right-from-line"] = "rbxassetid://74073639809355",
["arrow-right-left"] = "rbxassetid://77015754304300", ["arrow-right-to-line"] = "rbxassetid://78632510329852", ["arrow-up"] = "rbxassetid://89282378235317",
["arrow-up-0-1"] = "rbxassetid://105257823943016", ["arrow-up-1-0"] = "rbxassetid://134175521693798", ["arrow-up-a-z"] = "rbxassetid://77763416595160",
["arrow-up-down"] = "rbxassetid://81019887641527", ["arrow-up-from-dot"] = "rbxassetid://124408496673275", ["arrow-up-from-line"] =
"rbxassetid://95777664626453", ["arrow-up-left"] = "rbxassetid://123490598231261", ["arrow-up-narrow-wide"] = "rbxassetid://73006024672636", ["arrow-up-right"]
= "rbxassetid://129280608535523", ["arrow-up-to-line"] = "rbxassetid://108818207813537", ["arrow-up-wide-narrow"] = "rbxassetid://87437426951568",
["arrow-up-z-a"] = "rbxassetid://107546173611884", ["arrows-up-from-line"] = "rbxassetid://133710016938621", ["asterisk"] = "rbxassetid://88552752106723",
["at-sign"] = "rbxassetid://79059152889146", ["atom"] = "rbxassetid://73167696981648", ["audio-lines"] = "rbxassetid://70930641819242", ["audio-waveform"] =
"rbxassetid://86462036665209", ["award"] = "rbxassetid://132740088158419", ["axe"] = "rbxassetid://132405197863294", ["axis-3d"] =
"rbxassetid://122438676546804", ["baby"] = "rbxassetid://93472926933440", ["backpack"] = "rbxassetid://140420225386018", ["badge"] =
"rbxassetid://116620312917084", ["badge-alert"] = "rbxassetid://101829200081951", ["badge-cent"] = "rbxassetid://133345018873154", ["badge-check"] =
"rbxassetid://76078495178149", ["badge-dollar-sign"] = "rbxassetid://127139803581141", ["badge-euro"] = "rbxassetid://120016477674659", ["badge-indian-rupee"] =
 "rbxassetid://75659682309981", ["badge-info"] = "rbxassetid://131995373201472", ["badge-japanese-yen"] = "rbxassetid://99081574588615", ["badge-minus"] =
"rbxassetid://140321561183881", ["badge-percent"] = "rbxassetid://121359224294885", ["badge-plus"] = "rbxassetid://100325578561866", ["badge-pound-sterling"] =
"rbxassetid://119688217279444", ["badge-question-mark"] = "rbxassetid://121464963737502", ["badge-russian-ruble"] = "rbxassetid://108839463659864",
["badge-swiss-franc"] = "rbxassetid://91447608372740", ["badge-turkish-lira"] = "rbxassetid://137839965873529", ["badge-x"] = "rbxassetid://122931434733842",
["baggage-claim"] = "rbxassetid://86922213051957", ["ban"] = "rbxassetid://90767043015246", ["banana"] = "rbxassetid://140713420056179", ["bandage"] =
"rbxassetid://129660129590770", ["banknote"] = "rbxassetid://104840231536668", ["banknote-arrow-down"] = "rbxassetid://139366449345199", ["banknote-arrow-up"] =
 "rbxassetid://133758343082529", ["banknote-x"] = "rbxassetid://95348701438065", ["barcode"] = "rbxassetid://118473018143689", ["barrel"] =
"rbxassetid://130647115622774", ["baseline"] = "rbxassetid://124677132511270", ["bath"] = "rbxassetid://76031400297942", ["battery"] =
"rbxassetid://70765800346189", ["battery-charging"] = "rbxassetid://80139357470047", ["battery-full"] = "rbxassetid://70906718268972", ["battery-low"] =
"rbxassetid://139659256984314", ["battery-medium"] = "rbxassetid://105934079398915", ["battery-plus"] = "rbxassetid://91931341486966", ["battery-warning"] =
"rbxassetid://115230083817257", ["beaker"] = "rbxassetid://80902539995520", ["bean"] = "rbxassetid://89491967076869", ["bean-off"] =
"rbxassetid://98164436608714", ["bed"] = "rbxassetid://97726529032925", ["bed-double"] = "rbxassetid://73820193212911", ["bed-single"] =
"rbxassetid://113423940880634", ["beef"] = "rbxassetid://105850162318915", ["beer"] = "rbxassetid://116404978807744", ["beer-off"] =
"rbxassetid://120333134736361", ["bell"] = "rbxassetid://97392696311902", ["bell-dot"] = "rbxassetid://93161277118810", ["bell-electric"] =
"rbxassetid://100277767266983", ["bell-minus"] = "rbxassetid://126334890449727", ["bell-off"] = "rbxassetid://78560046118930", ["bell-plus"] =
"rbxassetid://77014333795836", ["bell-ring"] = "rbxassetid://94612128913941", ["between-horizontal-end"] = "rbxassetid://81602774794322",
["between-horizontal-start"] = "rbxassetid://76112384929846", ["between-vertical-end"] = "rbxassetid://72817612571631", ["between-vertical-start"] =
"rbxassetid://85278312190301", ["biceps-flexed"] = "rbxassetid://82004462003936", ["bike"] = "rbxassetid://102930322246035", ["binary"] =
"rbxassetid://91751953950088", ["binoculars"] = "rbxassetid://101460003267896", ["biohazard"] = "rbxassetid://95956532900432", ["bird"] =
"rbxassetid://132284145117371", ["birdhouse"] = "rbxassetid://83999157401433", ["bitcoin"] = "rbxassetid://95459240442938", ["blend"] =
"rbxassetid://111679612185257", ["blinds"] = "rbxassetid://71164165283925", ["blocks"] = "rbxassetid://72212693357737", ["bluetooth"] =
"rbxassetid://90506573139443", ["bluetooth-connected"] = "rbxassetid://96315134002985", ["bluetooth-off"] = "rbxassetid://80600044218117",
["bluetooth-searching"] = "rbxassetid://100673019606426", ["bold"] = "rbxassetid://116141470019166", ["bolt"] = "rbxassetid://102881251417484", ["bomb"] =
"rbxassetid://139223800924636", ["bone"] = "rbxassetid://111242153474115", ["book"] = "rbxassetid://125383279695672", ["book-a"] =
"rbxassetid://104067275658465", ["book-alert"] = "rbxassetid://124159928044853", ["book-audio"] = "rbxassetid://109208148317037", ["book-check"] =
"rbxassetid://115999656081696", ["book-copy"] = "rbxassetid://108543407492005", ["book-dashed"] = "rbxassetid://127430784795958", ["book-down"] =
"rbxassetid://101011730128222", ["book-headphones"] = "rbxassetid://108670200799574", ["book-heart"] = "rbxassetid://112788845135284", ["book-image"] =
"rbxassetid://80808285757226", ["book-key"] = "rbxassetid://116024426170705", ["book-lock"] = "rbxassetid://118765061220571", ["book-marked"] =
"rbxassetid://73211024251780", ["book-minus"] = "rbxassetid://112724962046282", ["book-open"] = "rbxassetid://129845326810392", ["book-open-check"] =
"rbxassetid://130848362492667", ["book-open-text"] = "rbxassetid://100629528672195", ["book-plus"] = "rbxassetid://140267785051233", ["book-text"] =
"rbxassetid://94011772484232", ["book-type"] = "rbxassetid://97817304725443", ["book-up"] = "rbxassetid://98640174079190", ["book-up-2"] =
"rbxassetid://130161620853665", ["book-user"] = "rbxassetid://128489189240523", ["book-x"] = "rbxassetid://118754548186537", ["bookmark"] =
"rbxassetid://121093149326239", ["bookmark-check"] = "rbxassetid://93940443347986", ["bookmark-minus"] = "rbxassetid://96807096039910", ["bookmark-plus"] =
"rbxassetid://121469724491615", ["bookmark-x"] = "rbxassetid://112272342584706", ["boom-box"] = "rbxassetid://99901322535868", ["bot"] =
"rbxassetid://80451686744860", ["bot-message-square"] = "rbxassetid://96145330292478", ["bot-off"] = "rbxassetid://140417690560013", ["bottle-wine"] =
"rbxassetid://131675403196921", ["bow-arrow"] = "rbxassetid://124089655150375", ["box"] = "rbxassetid://101768155599700", ["boxes"] =
"rbxassetid://136372617578355", ["braces"] = "rbxassetid://117761094704041", ["brackets"] = "rbxassetid://74368995728099", ["brain"] =
"rbxassetid://92424107303177", ["brain-circuit"] = "rbxassetid://70547962410202", ["brain-cog"] = "rbxassetid://132039205501538", ["brick-wall"] =
"rbxassetid://112878522258821", ["brick-wall-fire"] = "rbxassetid://92980588705520", ["brick-wall-shield"] = "rbxassetid://75954432775071", ["briefcase"] =
"rbxassetid://96754188164225", ["briefcase-business"] = "rbxassetid://129135125207283", ["briefcase-conveyor-belt"] = "rbxassetid://108665725653714",
["briefcase-medical"] = "rbxassetid://119917756334087", ["bring-to-front"] = "rbxassetid://132975903553748", ["brush"] = "rbxassetid://127035535799640",
["brush-cleaning"] = "rbxassetid://71728977448805", ["bubbles"] = "rbxassetid://106183424168227", ["bug"] = "rbxassetid://83626408925438", ["bug-off"] =
"rbxassetid://88020025049245", ["bug-play"] = "rbxassetid://80107955888092", ["building"] = "rbxassetid://110616258983082", ["building-2"] =
"rbxassetid://77873775611951", ["bus"] = "rbxassetid://133798469717463", ["bus-front"] = "rbxassetid://89863432456045", ["cable"] =
"rbxassetid://128449944504901", ["cable-car"] = "rbxassetid://128643682205596", ["cake"] = "rbxassetid://103131590503275", ["cake-slice"] =
"rbxassetid://136769828413242", ["calculator"] = "rbxassetid://74915716529646", ["calendar"] = "rbxassetid://114792700814035", ["calendar-1"] =
"rbxassetid://98458364171044", ["calendar-arrow-down"] = "rbxassetid://108415736543437", ["calendar-arrow-up"] = "rbxassetid://70574654109118",
["calendar-check"] = "rbxassetid://71551019465748", ["calendar-check-2"] = "rbxassetid://120231170248276", ["calendar-clock"] = "rbxassetid://119132152594595",
["calendar-cog"] = "rbxassetid://122402172360287", ["calendar-days"] = "rbxassetid://99072017568595", ["calendar-fold"] = "rbxassetid://117368871270394",
["calendar-heart"] = "rbxassetid://88839008103676", ["calendar-minus"] = "rbxassetid://137354318924383", ["calendar-minus-2"] = "rbxassetid://98846170279891",
["calendar-off"] = "rbxassetid://109726151749217", ["calendar-plus"] = "rbxassetid://125266115249843", ["calendar-plus-2"] = "rbxassetid://112264562093883",
["calendar-range"] = "rbxassetid://103641849247576", ["calendar-search"] = "rbxassetid://92010083223634", ["calendar-sync"] = "rbxassetid://78082218499697",
["calendar-x"] = "rbxassetid://106703374806500", ["calendar-x-2"] = "rbxassetid://107518051061147", ["camera"] = "rbxassetid://79950339943067", ["camera-off"] =
 "rbxassetid://81057636835256", ["candy"] = "rbxassetid://107812129154678", ["candy-cane"] = "rbxassetid://71689468772492", ["candy-off"] =
"rbxassetid://110232752314832", ["cannabis"] = "rbxassetid://98792006538601", ["captions"] = "rbxassetid://104960225031445", ["captions-off"] =
"rbxassetid://105223545364193", ["car"] = "rbxassetid://121065933462582", ["car-front"] = "rbxassetid://87380942739063", ["car-taxi-front"] =
"rbxassetid://122455403384057", ["caravan"] = "rbxassetid://120070979471783", ["card-sim"] = "rbxassetid://134490550095771", ["carrot"] =
"rbxassetid://119118221444304", ["case-lower"] = "rbxassetid://129303130603241", ["case-sensitive"] = "rbxassetid://125410273293056", ["case-upper"] =
"rbxassetid://111633433531325", ["cassette-tape"] = "rbxassetid://137065788934157", ["cast"] = "rbxassetid://98202245922071", ["castle"] =
"rbxassetid://119275077187784", ["cat"] = "rbxassetid://124252153404931", ["cctv"] = "rbxassetid://99979894766624", ["chart-area"] =
"rbxassetid://123446436762366", ["chart-bar"] = "rbxassetid://105389816384108", ["chart-bar-big"] = "rbxassetid://72336824986044", ["chart-bar-decreasing"] =
"rbxassetid://107217459044963", ["chart-bar-increasing"] = "rbxassetid://88268905998571", ["chart-bar-stacked"] = "rbxassetid://98478751113024",
["chart-candlestick"] = "rbxassetid://125676898615697", ["chart-column"] = "rbxassetid://97915995538580", ["chart-column-big"] = "rbxassetid://98598733210787",
["chart-column-decreasing"] = "rbxassetid://73586137373563", ["chart-column-increasing"] = "rbxassetid://120421615068601", ["chart-column-stacked"] =
"rbxassetid://86031449675105", ["chart-gantt"] = "rbxassetid://88811660555940", ["chart-line"] = "rbxassetid://101833156055618", ["chart-network"] =
"rbxassetid://104027882693561", ["chart-no-axes-column"] = "rbxassetid://94078751170351", ["chart-no-axes-column-decreasing"] = "rbxassetid://123371717192542",
["chart-no-axes-column-increasing"] = "rbxassetid://140383830943049", ["chart-no-axes-combined"] = "rbxassetid://121424233161912", ["chart-no-axes-gantt"] =
"rbxassetid://131936541106368", ["chart-pie"] = "rbxassetid://113412261630136", ["chart-scatter"] = "rbxassetid://108217585014571", ["chart-spline"] =
"rbxassetid://90307460742494", ["check"] = "rbxassetid://93898873302694", ["check-check"] = "rbxassetid://95183312173858", ["check-line"] =
"rbxassetid://115122343485290", ["chef-hat"] = "rbxassetid://121744015002573", ["cherry"] = "rbxassetid://139519182403183", ["chess-bishop"] =
"rbxassetid://121701705580238", ["chess-king"] = "rbxassetid://90885687223462", ["chess-knight"] = "rbxassetid://96467707042169", ["chess-pawn"] =
"rbxassetid://111318574652751", ["chess-queen"] = "rbxassetid://98304702099749", ["chess-rook"] = "rbxassetid://76223925830262", ["chevron-down"] =
"rbxassetid://134243273101015", ["chevron-first"] = "rbxassetid://105243363790238", ["chevron-last"] = "rbxassetid://89268452603731", ["chevron-left"] =
"rbxassetid://73780377692148", ["chevron-right"] = "rbxassetid://92473583511724", ["chevron-up"] = "rbxassetid://122444883127455", ["chevrons-down"] =
"rbxassetid://100524612205956", ["chevrons-down-up"] = "rbxassetid://139404716013205", ["chevrons-left"] = "rbxassetid://82617201744347",
["chevrons-left-right"] = "rbxassetid://87910685945204", ["chevrons-left-right-ellipsis"] = "rbxassetid://125035817741526", ["chevrons-right"] =
"rbxassetid://139121276490483", ["chevrons-right-left"] = "rbxassetid://87149546686569", ["chevrons-up"] = "rbxassetid://100467452364672", ["chevrons-up-down"]
= "rbxassetid://131833120209646", ["chromium"] = "rbxassetid://128165143739006", ["church"] = "rbxassetid://113714744350666", ["cigarette-off"] =
"rbxassetid://77797883078452", ["circle"] = "rbxassetid://130359823580534", ["circle-alert"] = "rbxassetid://83898160590116", ["circle-arrow-down"] =
"rbxassetid://95901860261344", ["circle-arrow-left"] = "rbxassetid://102148876968988", ["circle-arrow-out-down-left"] = "rbxassetid://140598097856694",
["circle-arrow-out-down-right"] = "rbxassetid://119952801379305", ["circle-arrow-out-up-left"] = "rbxassetid://132858212688303", ["circle-arrow-out-up-right"] =
 "rbxassetid://81783743753173", ["circle-arrow-right"] = "rbxassetid://70786767999559", ["circle-arrow-up"] = "rbxassetid://84395128546494", ["circle-check"] =
"rbxassetid://85262178816537", ["circle-check-big"] = "rbxassetid://93202927221730", ["circle-chevron-down"] = "rbxassetid://137069490345718",
["circle-chevron-left"] = "rbxassetid://130250009740827", ["circle-chevron-right"] = "rbxassetid://125943696958495", ["circle-chevron-up"] =
"rbxassetid://111223574026321", ["circle-dashed"] = "rbxassetid://126799443883746", ["circle-divide"] = "rbxassetid://106398997754208", ["circle-dollar-sign"] =
 "rbxassetid://91106238890387", ["circle-dot"] = "rbxassetid://82947033619201", ["circle-dot-dashed"] = "rbxassetid://111451232827180", ["circle-ellipsis"] =
"rbxassetid://91687150884779", ["circle-equal"] = "rbxassetid://95133963751438", ["circle-fading-arrow-up"] = "rbxassetid://104648212910336",
["circle-fading-plus"] = "rbxassetid://91847890443490", ["circle-gauge"] = "rbxassetid://108157549473765", ["circle-minus"] = "rbxassetid://133556159576809",
["circle-off"] = "rbxassetid://97923456918886", ["circle-parking"] = "rbxassetid://124034962915196", ["circle-parking-off"] = "rbxassetid://128369410981252",
["circle-pause"] = "rbxassetid://139337739700879", ["circle-percent"] = "rbxassetid://133311912860256", ["circle-play"] = "rbxassetid://120408917249739",
["circle-plus"] = "rbxassetid://113157136350384", ["circle-pound-sterling"] = "rbxassetid://105476153083828", ["circle-power"] = "rbxassetid://140676030155098",
 ["circle-question-mark"] = "rbxassetid://97516698664325", ["circle-slash"] = "rbxassetid://125206439913049", ["circle-slash-2"] =
"rbxassetid://136766902186549", ["circle-small"] = "rbxassetid://73685402843600", ["circle-star"] = "rbxassetid://120318414957104", ["circle-stop"] =
"rbxassetid://87400503942659", ["circle-user"] = "rbxassetid://136220511671311", ["circle-user-round"] = "rbxassetid://95489465399880", ["circle-x"] =
"rbxassetid://76821953846248", ["circuit-board"] = "rbxassetid://107695264369312", ["citrus"] = "rbxassetid://139018222976433", ["clapperboard"] =
"rbxassetid://132660667070200", ["clipboard"] = "rbxassetid://89601995828423", ["clipboard-check"] = "rbxassetid://92649798577170", ["clipboard-clock"] =
"rbxassetid://123957515687745", ["clipboard-copy"] = "rbxassetid://125851897718493", ["clipboard-list"] = "rbxassetid://96460215958908", ["clipboard-minus"] =
"rbxassetid://107968008485671", ["clipboard-paste"] = "rbxassetid://74382068849983", ["clipboard-pen"] = "rbxassetid://75290966822953", ["clipboard-pen-line"] =
 "rbxassetid://77711589791615", ["clipboard-plus"] = "rbxassetid://134285318675662", ["clipboard-type"] = "rbxassetid://89949374318028", ["clipboard-x"] =
"rbxassetid://102222456890103", ["clock"] = "rbxassetid://121808839832144", ["clock-1"] = "rbxassetid://129363225422045", ["clock-10"] =
"rbxassetid://104332695855541", ["clock-11"] = "rbxassetid://119023205186105", ["clock-12"] = "rbxassetid://117789618723068", ["clock-2"] =
"rbxassetid://134710777209413", ["clock-3"] = "rbxassetid://136385631189327", ["clock-4"] = "rbxassetid://121808839832144", ["clock-5"] =
"rbxassetid://85082019959457", ["clock-6"] = "rbxassetid://71009733505593", ["clock-7"] = "rbxassetid://103111188546225", ["clock-8"] =
"rbxassetid://110059272125337", ["clock-9"] = "rbxassetid://77610027126437", ["clock-alert"] = "rbxassetid://97157344465162", ["clock-arrow-down"] =
"rbxassetid://92349314416042", ["clock-arrow-up"] = "rbxassetid://111484286332629", ["clock-check"] = "rbxassetid://85231630218857", ["clock-fading"] =
"rbxassetid://93205297285245", ["clock-plus"] = "rbxassetid://93367709263150", ["closed-caption"] = "rbxassetid://99832644030788", ["cloud"] =
"rbxassetid://121226497050352", ["cloud-alert"] = "rbxassetid://91967273658626", ["cloud-check"] = "rbxassetid://97318598202432", ["cloud-cog"] =
"rbxassetid://96497764065749", ["cloud-download"] = "rbxassetid://121435581993566", ["cloud-drizzle"] = "rbxassetid://139525315752605", ["cloud-fog"] =
"rbxassetid://76650233148776", ["cloud-hail"] = "rbxassetid://72320462748242", ["cloud-lightning"] = "rbxassetid://133517088924849", ["cloud-moon"] =
"rbxassetid://71938114737914", ["cloud-moon-rain"] = "rbxassetid://127667837827018", ["cloud-off"] = "rbxassetid://131907154501444", ["cloud-rain"] =
"rbxassetid://105547081967408", ["cloud-rain-wind"] = "rbxassetid://107414583736721", ["cloud-snow"] = "rbxassetid://72307126270226", ["cloud-sun"] =
"rbxassetid://86114208148727", ["cloud-sun-rain"] = "rbxassetid://99041604425705", ["cloud-upload"] = "rbxassetid://93307473217005", ["cloudy"] =
"rbxassetid://105360479023346", ["clover"] = "rbxassetid://74925550436750", ["club"] = "rbxassetid://108490365816628", ["code"] =
"rbxassetid://107380207681249", ["code-xml"] = "rbxassetid://130150477351734", ["codepen"] = "rbxassetid://135643965971885", ["codesandbox"] =
"rbxassetid://106911852964823", ["coffee"] = "rbxassetid://106864403231093", ["cog"] = "rbxassetid://116544501716299", ["coins"] =
"rbxassetid://116510979641930", ["columns-2"] = "rbxassetid://113004100221850", ["columns-3"] = "rbxassetid://115223357399375", ["columns-3-cog"] =
"rbxassetid://121589691981064", ["columns-4"] = "rbxassetid://130807991968419", ["combine"] = "rbxassetid://79908476334048", ["command"] =
"rbxassetid://93648221906330", ["compass"] = "rbxassetid://115123411028382", ["component"] = "rbxassetid://110027788875080", ["computer"] =
"rbxassetid://77480056459407", ["concierge-bell"] = "rbxassetid://140384259310436", ["cone"] = "rbxassetid://97759550688437", ["construction"] =
"rbxassetid://106539489968173", ["contact"] = "rbxassetid://75868297719012", ["contact-round"] = "rbxassetid://71907624112229", ["container"] =
"rbxassetid://91507237573499", ["contrast"] = "rbxassetid://112796643981497", ["cookie"] = "rbxassetid://73159504540002", ["cooking-pot"] =
"rbxassetid://94959783129799", ["copy"] = "rbxassetid://78979572434545", ["copy-check"] = "rbxassetid://91177247988892", ["copy-minus"] =
"rbxassetid://109524509933035", ["copy-plus"] = "rbxassetid://113618379616952", ["copy-slash"] = "rbxassetid://93805787810390", ["copy-x"] =
"rbxassetid://106557557978061", ["copyleft"] = "rbxassetid://78559055698593", ["copyright"] = "rbxassetid://129433635747111", ["corner-down-left"] =
"rbxassetid://90473561177832", ["corner-down-right"] = "rbxassetid://86512767702085", ["corner-left-down"] = "rbxassetid://139876989150630", ["corner-left-up"]
= "rbxassetid://126228268096099", ["corner-right-down"] = "rbxassetid://89237035551302", ["corner-right-up"] = "rbxassetid://112851237026705",
["corner-up-left"] = "rbxassetid://84669279763024", ["corner-up-right"] = "rbxassetid://115099889693145", ["cpu"] = "rbxassetid://77549309870247",
["creative-commons"] = "rbxassetid://90408210735312", ["credit-card"] = "rbxassetid://99163352872346", ["croissant"] = "rbxassetid://130710485559420", ["crop"]
= "rbxassetid://116344601101413", ["cross"] = "rbxassetid://101833377863588", ["crosshair"] = "rbxassetid://134242818164054", ["crown"] =
"rbxassetid://127843403295538", ["cuboid"] = "rbxassetid://75618807946111", ["cup-soda"] = "rbxassetid://121098640829562", ["currency"] =
"rbxassetid://90551250119972", ["cylinder"] = "rbxassetid://90569677179169", ["dam"] = "rbxassetid://76874486231393", ["database"] =
"rbxassetid://126791525623846", ["database-backup"] = "rbxassetid://103403210984699", ["database-zap"] = "rbxassetid://131199921258418", ["decimals-arrow-left"]
 = "rbxassetid://120198500638749", ["decimals-arrow-right"] = "rbxassetid://118263047146797", ["delete"] = "rbxassetid://126279426372342", ["dessert"] =
"rbxassetid://71508133278830", ["diameter"] = "rbxassetid://97429051503783", ["diamond"] = "rbxassetid://105846996304890", ["diamond-minus"] =
"rbxassetid://128989071438290", ["diamond-percent"] = "rbxassetid://107717860105959", ["diamond-plus"] = "rbxassetid://134701163723675", ["dice-1"] =
"rbxassetid://112650149591038", ["dice-2"] = "rbxassetid://112278274566793", ["dice-3"] = "rbxassetid://118526270626312", ["dice-4"] =
"rbxassetid://113365650364004", ["dice-5"] = "rbxassetid://72768312430593", ["dice-6"] = "rbxassetid://85376239182543", ["dices"] =
"rbxassetid://81268120302865", ["diff"] = "rbxassetid://135052708609715", ["disc"] = "rbxassetid://101908120120777", ["disc-2"] = "rbxassetid://91419420404185",
 ["disc-3"] = "rbxassetid://135470554736048", ["disc-album"] = "rbxassetid://74693460404344", ["divide"] = "rbxassetid://136678191878278", ["dna"] =
"rbxassetid://74007982981741", ["dna-off"] = "rbxassetid://89612426361540", ["dock"] = "rbxassetid://121997427160252", ["dog"] = "rbxassetid://71920105558570",
["dollar-sign"] = "rbxassetid://127320961224019", ["donut"] = "rbxassetid://72204922742657", ["door-closed"] = "rbxassetid://136249099949073",
["door-closed-locked"] = "rbxassetid://74027613267551", ["door-open"] = "rbxassetid://91306356501736", ["dot"] = "rbxassetid://137321056643916", ["download"] =
"rbxassetid://134814648082393", ["drafting-compass"] = "rbxassetid://99701976182841", ["drama"] = "rbxassetid://110297795801577", ["dribbble"] =
"rbxassetid://80231809663849", ["drill"] = "rbxassetid://108644821412796", ["drone"] = "rbxassetid://117299095794783", ["droplet"] =
"rbxassetid://100597455015098", ["droplet-off"] = "rbxassetid://119365002225172", ["droplets"] = "rbxassetid://140111846025180", ["drum"] =
"rbxassetid://136979060344890", ["drumstick"] = "rbxassetid://104662462521709", ["dumbbell"] = "rbxassetid://80277236776212", ["ear"] =
"rbxassetid://121894949934209", ["ear-off"] = "rbxassetid://87421916192807", ["earth"] = "rbxassetid://76231597751076", ["earth-lock"] =
"rbxassetid://88814147073745", ["eclipse"] = "rbxassetid://114829622118222", ["egg"] = "rbxassetid://117851493400222", ["egg-fried"] =
"rbxassetid://90622538210545", ["egg-off"] = "rbxassetid://92288321309285", ["ellipsis"] = "rbxassetid://140019550645825", ["ellipsis-vertical"] =
"rbxassetid://117978708573781", ["equal"] = "rbxassetid://123467780715624", ["equal-approximately"] = "rbxassetid://105382689698323", ["equal-not"] =
"rbxassetid://76864449458032", ["eraser"] = "rbxassetid://133957773112410", ["ethernet-port"] = "rbxassetid://75391715149314", ["euro"] =
"rbxassetid://72229646524456", ["ev-charger"] = "rbxassetid://97906158859623", ["expand"] = "rbxassetid://137492887754537", ["external-link"] =
"rbxassetid://129331830773832", ["eye"] = "rbxassetid://100033680381365", ["eye-closed"] = "rbxassetid://111063268625789", ["eye-off"] =
"rbxassetid://135928786788378", ["facebook"] = "rbxassetid://72098528632192", ["factory"] = "rbxassetid://102170024318039", ["fan"] =
"rbxassetid://78391400440696", ["fast-forward"] = "rbxassetid://121615540167909", ["feather"] = "rbxassetid://91872927606406", ["fence"] =
"rbxassetid://123451565578029", ["ferris-wheel"] = "rbxassetid://79729205796176", ["figma"] = "rbxassetid://134182122852301", ["file"] =
"rbxassetid://74748492079329", ["file-archive"] = "rbxassetid://77018106869967", ["file-axis-3d"] = "rbxassetid://133912328009885", ["file-badge"] =
"rbxassetid://74564895394477", ["file-box"] = "rbxassetid://119264004071690", ["file-braces"] = "rbxassetid://95314128621234", ["file-braces-corner"] =
"rbxassetid://77253337986109", ["file-chart-column"] = "rbxassetid://82048481252560", ["file-chart-column-increasing"] = "rbxassetid://134449481172067",
["file-chart-line"] = "rbxassetid://71954360551345", ["file-chart-pie"] = "rbxassetid://81072193564497", ["file-check"] = "rbxassetid://82604001452455",
["file-check-corner"] = "rbxassetid://76295552859171", ["file-clock"] = "rbxassetid://102325208830990", ["file-code"] = "rbxassetid://130978036895504",
["file-code-corner"] = "rbxassetid://78293841184371", ["file-cog"] = "rbxassetid://101385347151368", ["file-diff"] = "rbxassetid://96147216772241",
["file-digit"] = "rbxassetid://89220220354580", ["file-down"] = "rbxassetid://120650154178290", ["file-exclamation-point"] = "rbxassetid://102821865889635",
["file-headphone"] = "rbxassetid://100533735901986", ["file-heart"] = "rbxassetid://132214916401696", ["file-image"] = "rbxassetid://123334057511782",
["file-input"] = "rbxassetid://124728604166044", ["file-key"] = "rbxassetid://118790255921100", ["file-lock"] = "rbxassetid://72170228691242", ["file-minus"] =
"rbxassetid://111014798459222", ["file-minus-corner"] = "rbxassetid://119263271735124", ["file-music"] = "rbxassetid://134948051536671", ["file-output"] =
"rbxassetid://92146832572911", ["file-pen"] = "rbxassetid://79556179730240", ["file-pen-line"] = "rbxassetid://104622936345006", ["file-play"] =
"rbxassetid://89006821567838", ["file-plus"] = "rbxassetid://78881710800060", ["file-plus-corner"] = "rbxassetid://76544604043974", ["file-question-mark"] =
"rbxassetid://127617422859576", ["file-scan"] = "rbxassetid://129480105228213", ["file-search"] = "rbxassetid://97780235974933", ["file-search-corner"] =
"rbxassetid://90974165234008", ["file-signal"] = "rbxassetid://122070252538165", ["file-sliders"] = "rbxassetid://85787771732439", ["file-spreadsheet"] =
"rbxassetid://134501869359270", ["file-stack"] = "rbxassetid://138929929862605", ["file-symlink"] = "rbxassetid://91865722036510", ["file-terminal"] =
"rbxassetid://116757454755476", ["file-text"] = "rbxassetid://90496405707281", ["file-type"] = "rbxassetid://115272552799361", ["file-type-corner"] =
"rbxassetid://124902230275209", ["file-up"] = "rbxassetid://131173039312748", ["file-user"] = "rbxassetid://99552018455009", ["file-video-camera"] =
"rbxassetid://81719056173960", ["file-volume"] = "rbxassetid://111264764438958", ["file-x"] = "rbxassetid://107333775515154", ["file-x-corner"] =
"rbxassetid://87554136773609", ["files"] = "rbxassetid://102806336233202", ["film"] = "rbxassetid://120978945609706", ["fingerprint"] =
"rbxassetid://112173305232811", ["fire-extinguisher"] = "rbxassetid://111643493006960", ["fish"] = "rbxassetid://124360663785796", ["fish-off"] =
"rbxassetid://89756724887508", ["fish-symbol"] = "rbxassetid://118475177681618", ["flag"] = "rbxassetid://78183383236196", ["flag-off"] =
"rbxassetid://112944528856799", ["flag-triangle-left"] = "rbxassetid://88045221285272", ["flag-triangle-right"] = "rbxassetid://108292480304566", ["flame"] =
"rbxassetid://98218034436456", ["flame-kindling"] = "rbxassetid://139728976917928", ["flashlight"] = "rbxassetid://100286985600444", ["flashlight-off"] =
"rbxassetid://79780362871740", ["flask-conical"] = "rbxassetid://128406680901165", ["flask-conical-off"] = "rbxassetid://112597970025298", ["flask-round"] =
"rbxassetid://127508287324940", ["flip-horizontal"] = "rbxassetid://122937530107837", ["flip-horizontal-2"] = "rbxassetid://103726993598186", ["flip-vertical"]
= "rbxassetid://108003917346888", ["flip-vertical-2"] = "rbxassetid://103836358956328", ["flower"] = "rbxassetid://86129438272762", ["flower-2"] =
"rbxassetid://72934574245145", ["focus"] = "rbxassetid://87493973153317", ["fold-horizontal"] = "rbxassetid://92835712442240", ["fold-vertical"] =
"rbxassetid://108873727253656", ["folder"] = "rbxassetid://80846616596607", ["folder-archive"] = "rbxassetid://97312009460206", ["folder-check"] =
"rbxassetid://128492920904557", ["folder-clock"] = "rbxassetid://111964836738545", ["folder-closed"] = "rbxassetid://118286209350843", ["folder-code"] =
"rbxassetid://70624096349370", ["folder-cog"] = "rbxassetid://85299519462846", ["folder-dot"] = "rbxassetid://138687772725278", ["folder-down"] =
"rbxassetid://118044108459225", ["folder-git"] = "rbxassetid://121885778095158", ["folder-git-2"] = "rbxassetid://101394054141166", ["folder-heart"] =
"rbxassetid://79104747211105", ["folder-input"] = "rbxassetid://90699920697871", ["folder-kanban"] = "rbxassetid://78313285104072", ["folder-key"] =
"rbxassetid://85270407596791", ["folder-lock"] = "rbxassetid://119201572260567", ["folder-minus"] = "rbxassetid://85648718999010", ["folder-open"] =
"rbxassetid://76018996254888", ["folder-open-dot"] = "rbxassetid://74741494767354", ["folder-output"] = "rbxassetid://101532447937612", ["folder-pen"] =
"rbxassetid://112770491173911", ["folder-plus"] = "rbxassetid://91865663406119", ["folder-root"] = "rbxassetid://103333751154693", ["folder-search"] =
"rbxassetid://110568075123861", ["folder-search-2"] = "rbxassetid://71276453442655", ["folder-symlink"] = "rbxassetid://127485747227189", ["folder-sync"] =
"rbxassetid://91544602659796", ["folder-tree"] = "rbxassetid://85577554337861", ["folder-up"] = "rbxassetid://72008269765857", ["folder-x"] =
"rbxassetid://91699618247635", ["folders"] = "rbxassetid://110351216219061", ["footprints"] = "rbxassetid://139192589041315", ["forklift"] =
"rbxassetid://72030930983101", ["forward"] = "rbxassetid://97545944739523", ["frame"] = "rbxassetid://109080612832751", ["framer"] =
"rbxassetid://108384807262391", ["frown"] = "rbxassetid://124407301067982", ["fuel"] = "rbxassetid://106447647274511", ["fullscreen"] =
"rbxassetid://77793665526178", ["funnel"] = "rbxassetid://108829540827529", ["funnel-plus"] = "rbxassetid://100780233821928", ["funnel-x"] =
"rbxassetid://70984385812555", ["gallery-horizontal"] = "rbxassetid://80004001442122", ["gallery-horizontal-end"] = "rbxassetid://74672430161161",
["gallery-thumbnails"] = "rbxassetid://136219289862706", ["gallery-vertical"] = "rbxassetid://119299431466725", ["gallery-vertical-end"] =
"rbxassetid://106461402088317", ["gamepad"] = "rbxassetid://121607283959010", ["gamepad-2"] = "rbxassetid://92483947987410", ["gamepad-directional"] =
"rbxassetid://84342305212226", ["gauge"] = "rbxassetid://110273524101447", ["gavel"] = "rbxassetid://78952298198456", ["gem"] = "rbxassetid://112904952151156",
["georgian-lari"] = "rbxassetid://98084432591687", ["ghost"] = "rbxassetid://113822048130017", ["gift"] = "rbxassetid://109855212076373", ["git-branch"] =
"rbxassetid://90490195516649", ["git-branch-minus"] = "rbxassetid://97385010649411", ["git-branch-plus"] = "rbxassetid://125944221134316",
["git-commit-horizontal"] = "rbxassetid://133646041800147", ["git-commit-vertical"] = "rbxassetid://122098032990350", ["git-compare"] =
"rbxassetid://91945124438792", ["git-compare-arrows"] = "rbxassetid://84874426520216", ["git-fork"] = "rbxassetid://89954992404765", ["git-graph"] =
"rbxassetid://86166832019304", ["git-merge"] = "rbxassetid://131833355158059", ["git-pull-request"] = "rbxassetid://138463010991471", ["git-pull-request-arrow"]
 = "rbxassetid://94507974577439", ["git-pull-request-closed"] = "rbxassetid://78070600389091", ["git-pull-request-create"] = "rbxassetid://105929577383926",
["git-pull-request-create-arrow"] = "rbxassetid://127422677061091", ["git-pull-request-draft"] = "rbxassetid://76173459869943", ["github"] =
"rbxassetid://120349554354380", ["gitlab"] = "rbxassetid://114054627192933", ["glass-water"] = "rbxassetid://115526102400988", ["glasses"] =
"rbxassetid://87936407455373", ["globe"] = "rbxassetid://114238209622913", ["globe-lock"] = "rbxassetid://134065526704402", ["goal"] =
"rbxassetid://120517954878160", ["gpu"] = "rbxassetid://95577823614219", ["graduation-cap"] = "rbxassetid://93771896340220", ["grape"] =
"rbxassetid://134760640415561", ["grid-2x2"] = "rbxassetid://99050491897640", ["grid-2x2-check"] = "rbxassetid://138468840220821", ["grid-2x2-plus"] =
"rbxassetid://91811610580247", ["grid-2x2-x"] = "rbxassetid://72407303981388", ["grid-3x2"] = "rbxassetid://95528684210010", ["grid-3x3"] =
"rbxassetid://70419024781206", ["grip"] = "rbxassetid://109058783556768", ["grip-horizontal"] = "rbxassetid://136255899715930", ["grip-vertical"] =
"rbxassetid://137183678565296", ["group"] = "rbxassetid://107643418926671", ["guitar"] = "rbxassetid://75915531867926", ["ham"] = "rbxassetid://74465607934635",
 ["hamburger"] = "rbxassetid://93086916815495", ["hammer"] = "rbxassetid://83545120140895", ["hand"] = "rbxassetid://130703864968637", ["hand-coins"] =
"rbxassetid://126990543175462", ["hand-fist"] = "rbxassetid://83341608917591", ["hand-grab"] = "rbxassetid://88867162163985", ["hand-heart"] =
"rbxassetid://117507367668412", ["hand-helping"] = "rbxassetid://89897738419446", ["hand-metal"] = "rbxassetid://113619498548713", ["hand-platter"] =
"rbxassetid://88594727743168", ["handbag"] = "rbxassetid://135675846264061", ["handshake"] = "rbxassetid://78442115255814", ["hard-drive"] =
"rbxassetid://88183305858463", ["hard-drive-download"] = "rbxassetid://73913801230614", ["hard-drive-upload"] = "rbxassetid://85762133615118", ["hard-hat"] =
"rbxassetid://128050846767382", ["hash"] = "rbxassetid://82890331678520", ["hat-glasses"] = "rbxassetid://101165538224815", ["haze"] =
"rbxassetid://108857561768901", ["hdmi-port"] = "rbxassetid://103693661037020", ["heading"] = "rbxassetid://129254312067735", ["heading-1"] =
"rbxassetid://118129315662110", ["heading-2"] = "rbxassetid://110209069670094", ["heading-3"] = "rbxassetid://90267885237062", ["heading-4"] =
"rbxassetid://129625620307602", ["heading-5"] = "rbxassetid://120386663181267", ["heading-6"] = "rbxassetid://90959079775093", ["headphone-off"] =
"rbxassetid://85038251615641", ["headphones"] = "rbxassetid://118833729589183", ["headset"] = "rbxassetid://129269236787694", ["heart"] =
"rbxassetid://116559368303288", ["heart-crack"] = "rbxassetid://110987638564119", ["heart-handshake"] = "rbxassetid://111483078692002", ["heart-minus"] =
"rbxassetid://96827380163326", ["heart-off"] = "rbxassetid://89748414415617", ["heart-plus"] = "rbxassetid://94877796283249", ["heart-pulse"] =
"rbxassetid://129352925579546", ["heater"] = "rbxassetid://140478466880916", ["helicopter"] = "rbxassetid://111557171735930", ["hexagon"] =
"rbxassetid://127592089339199", ["highlighter"] = "rbxassetid://77411555641113", ["history"] = "rbxassetid://123980022019922", ["hop"] =
"rbxassetid://82778923997672", ["hop-off"] = "rbxassetid://103386036934034", ["hospital"] = "rbxassetid://105868763850707", ["hotel"] =
"rbxassetid://132283390859718", ["hourglass"] = "rbxassetid://86160434939203", ["house"] = "rbxassetid://98755624629571", ["house-heart"] =
"rbxassetid://136054771868597", ["house-plug"] = "rbxassetid://71438263712075", ["house-plus"] = "rbxassetid://118495165208309", ["house-wifi"] =
"rbxassetid://126495519725698", ["ice-cream-bowl"] = "rbxassetid://124867218454386", ["ice-cream-cone"] = "rbxassetid://90751397288639", ["id-card"] =
"rbxassetid://75354294622640", ["id-card-lanyard"] = "rbxassetid://90761480469224", ["image-down"] = "rbxassetid://78972295741235", ["image-minus"] =
"rbxassetid://101066016918565", ["image-off"] = "rbxassetid://81934811700938", ["image-play"] = "rbxassetid://129501806784210", ["image-plus"] =
"rbxassetid://70391970623917", ["image-up"] = "rbxassetid://126610009605241", ["image-upscale"] = "rbxassetid://106963545024679", ["images"] =
"rbxassetid://79350649395557", ["import"] = "rbxassetid://116545008906029", ["inbox"] = "rbxassetid://112591360302868", ["indian-rupee"] =
"rbxassetid://113038778381805", ["infinity"] = "rbxassetid://98083086936965", ["info"] = "rbxassetid://124560466474914", ["inspection-panel"] =
"rbxassetid://70905313146088", ["instagram"] = "rbxassetid://119864798614855", ["italic"] = "rbxassetid://96220378864282", ["iteration-ccw"] =
"rbxassetid://140221832794083", ["iteration-cw"] = "rbxassetid://95534489554662", ["japanese-yen"] = "rbxassetid://106362863465813", ["joystick"] =
"rbxassetid://99416790224739", ["kanban"] = "rbxassetid://125934100055431", ["kayak"] = "rbxassetid://136107544609389", ["key"] = "rbxassetid://96510194465420",
 ["key-round"] = "rbxassetid://83619031955390", ["key-square"] = "rbxassetid://94621420033649", ["keyboard"] = "rbxassetid://121474456068237",
["keyboard-music"] = "rbxassetid://121058541758636", ["keyboard-off"] = "rbxassetid://92466375369772", ["lamp"] = "rbxassetid://110730830653382",
["lamp-ceiling"] = "rbxassetid://80032758469141", ["lamp-desk"] = "rbxassetid://85290686983238", ["lamp-floor"] = "rbxassetid://104585881375892",
["lamp-wall-down"] = "rbxassetid://91271394132073", ["lamp-wall-up"] = "rbxassetid://132141464337445", ["land-plot"] = "rbxassetid://96449039620294",
["landmark"] = "rbxassetid://76885079756393", ["languages"] = "rbxassetid://90816903776498", ["laptop"] = "rbxassetid://111387063244975", ["laptop-minimal"] =
"rbxassetid://136705765566068", ["laptop-minimal-check"] = "rbxassetid://114352019833865", ["lasso"] = "rbxassetid://121072936884007", ["lasso-select"] =
"rbxassetid://105609719912753", ["laugh"] = "rbxassetid://104491311361166", ["layers"] = "rbxassetid://81973586053257", ["layers-2"] =
"rbxassetid://70536710516357", ["layout-dashboard"] = "rbxassetid://139929981863901", ["layout-grid"] = "rbxassetid://81344910161871", ["layout-list"] =
"rbxassetid://87462136296578", ["layout-panel-left"] = "rbxassetid://125092469751491", ["layout-panel-top"] = "rbxassetid://91943941515944", ["layout-template"]
 = "rbxassetid://115564446417985", ["leaf"] = "rbxassetid://119951075637174", ["leafy-green"] = "rbxassetid://105146290493154", ["lectern"] =
"rbxassetid://106166425183862", ["library"] = "rbxassetid://114334671982047", ["library-big"] = "rbxassetid://106794530191412", ["life-buoy"] =
"rbxassetid://81168450671956", ["ligature"] = "rbxassetid://111397873269411", ["lightbulb"] = "rbxassetid://103871245626488", ["lightbulb-off"] =
"rbxassetid://83795722296178", ["line-squiggle"] = "rbxassetid://109555164424447", ["link"] = "rbxassetid://131607023382430", ["link-2"] =
"rbxassetid://86072351557466", ["link-2-off"] = "rbxassetid://76885956296867", ["linkedin"] = "rbxassetid://132842789255788", ["list"] =
"rbxassetid://113179976918783", ["list-check"] = "rbxassetid://72374358471156", ["list-checks"] = "rbxassetid://99809353635593", ["list-chevrons-down-up"] =
"rbxassetid://137409641500711", ["list-chevrons-up-down"] = "rbxassetid://81825351389084", ["list-collapse"] = "rbxassetid://124505247702401", ["list-end"] =
"rbxassetid://77650610048119", ["list-filter"] = "rbxassetid://103321376129527", ["list-filter-plus"] = "rbxassetid://96385120752336", ["list-indent-decrease"]
= "rbxassetid://137879979228193", ["list-indent-increase"] = "rbxassetid://79051053161201", ["list-minus"] = "rbxassetid://138507965142671", ["list-music"] =
"rbxassetid://126380635781840", ["list-ordered"] = "rbxassetid://83212528113913", ["list-plus"] = "rbxassetid://112384738137814", ["list-restart"] =
"rbxassetid://91703153577421", ["list-start"] = "rbxassetid://84828348299727", ["list-todo"] = "rbxassetid://132980603752108", ["list-tree"] =
"rbxassetid://97685396239010", ["list-video"] = "rbxassetid://93648525452489", ["list-x"] = "rbxassetid://113025303988861", ["loader"] =
"rbxassetid://78408734580845", ["loader-circle"] = "rbxassetid://116535712789945", ["loader-pinwheel"] = "rbxassetid://108513357940900", ["locate"] =
"rbxassetid://84467676590391", ["locate-fixed"] = "rbxassetid://137367361548433", ["locate-off"] = "rbxassetid://73729216338137", ["lock"] =
"rbxassetid://134724289526879", ["lock-keyhole"] = "rbxassetid://78672912777756", ["lock-keyhole-open"] = "rbxassetid://110863509313073", ["lock-open"] =
"rbxassetid://93597915325122", ["log-in"] = "rbxassetid://103768533135201", ["log-out"] = "rbxassetid://84895399304975", ["logs"] =
"rbxassetid://89772091251787", ["lollipop"] = "rbxassetid://84681611583044", ["luggage"] = "rbxassetid://76619236486400", ["magnet"] =
"rbxassetid://135162361226972", ["mail"] = "rbxassetid://103945161245599", ["mail-check"] = "rbxassetid://86921536259917", ["mail-minus"] =
"rbxassetid://81989813236553", ["mail-open"] = "rbxassetid://122785416858638", ["mail-plus"] = "rbxassetid://104886401588341", ["mail-question-mark"] =
"rbxassetid://126540170949819", ["mail-search"] = "rbxassetid://135616173775287", ["mail-warning"] = "rbxassetid://81495303676089", ["mail-x"] =
"rbxassetid://74607841705644", ["mailbox"] = "rbxassetid://82765503320335", ["mails"] = "rbxassetid://90673453450080", ["map"] = "rbxassetid://95107167260947",
["map-minus"] = "rbxassetid://129525760577747", ["map-pin"] = "rbxassetid://84279202219901", ["map-pin-check"] = "rbxassetid://118110914690154",
["map-pin-check-inside"] = "rbxassetid://107130529843809", ["map-pin-house"] = "rbxassetid://80546885029816", ["map-pin-minus"] = "rbxassetid://74518762643623",
 ["map-pin-minus-inside"] = "rbxassetid://79005529692964", ["map-pin-off"] = "rbxassetid://82474689391020", ["map-pin-pen"] = "rbxassetid://113515395277504",
["map-pin-plus"] = "rbxassetid://91875228967029", ["map-pin-plus-inside"] = "rbxassetid://134639656514430", ["map-pin-x"] = "rbxassetid://101085273547316",
["map-pin-x-inside"] = "rbxassetid://126235934252379", ["map-pinned"] = "rbxassetid://103963788475034", ["map-plus"] = "rbxassetid://129388826743495", ["mars"]
= "rbxassetid://111287112372511", ["mars-stroke"] = "rbxassetid://131973193186828", ["martini"] = "rbxassetid://82977695401058", ["maximize"] =
"rbxassetid://76045941763188", ["maximize-2"] = "rbxassetid://73085922906397", ["medal"] = "rbxassetid://79016002264450", ["megaphone"] =
"rbxassetid://118759541854879", ["megaphone-off"] = "rbxassetid://124280774193935", ["meh"] = "rbxassetid://132197867028557", ["memory-stick"] =
"rbxassetid://93212591343119", ["menu"] = "rbxassetid://77021539815611", ["merge"] = "rbxassetid://126201866476775", ["message-circle"] =
"rbxassetid://127255077587058", ["message-circle-code"] = "rbxassetid://112865244991651", ["message-circle-dashed"] = "rbxassetid://81525157881897",
["message-circle-heart"] = "rbxassetid://101990756073677", ["message-circle-more"] = "rbxassetid://92856823884663", ["message-circle-off"] =
"rbxassetid://134955643890328", ["message-circle-plus"] = "rbxassetid://106562979649273", ["message-circle-question-mark"] = "rbxassetid://107700302759934",
["message-circle-reply"] = "rbxassetid://137071749508334", ["message-circle-warning"] = "rbxassetid://119020096067894", ["message-circle-x"] =
"rbxassetid://126843387725536", ["message-square"] = "rbxassetid://83881670383280", ["message-square-code"] = "rbxassetid://110968863152123",
["message-square-dashed"] = "rbxassetid://107653455516238", ["message-square-diff"] = "rbxassetid://75472190472625", ["message-square-dot"] =
"rbxassetid://127806382463916", ["message-square-heart"] = "rbxassetid://75612811742074", ["message-square-lock"] = "rbxassetid://81268215619563",
["message-square-more"] = "rbxassetid://120139782405970", ["message-square-off"] = "rbxassetid://99961019005789", ["message-square-plus"] =
"rbxassetid://76934450256199", ["message-square-quote"] = "rbxassetid://116670768629340", ["message-square-reply"] = "rbxassetid://130985622754637",
["message-square-share"] = "rbxassetid://131017005324026", ["message-square-text"] = "rbxassetid://94899503194205", ["message-square-warning"] =
"rbxassetid://138432903962261", ["message-square-x"] = "rbxassetid://137285463279462", ["messages-square"] = "rbxassetid://97532166733358", ["mic"] =
"rbxassetid://89640799126523", ["mic-off"] = "rbxassetid://82123034444822", ["mic-vocal"] = "rbxassetid://99082286164362", ["microchip"] =
"rbxassetid://73937907669903", ["microscope"] = "rbxassetid://116875530102782", ["microwave"] = "rbxassetid://108411735353008", ["milestone"] =
"rbxassetid://101618292325920", ["milk"] = "rbxassetid://96221903896918", ["milk-off"] = "rbxassetid://72388480962742", ["minimize"] =
"rbxassetid://121304296213645", ["minimize-2"] = "rbxassetid://116269596042539", ["minus"] = "rbxassetid://118026365011536", ["monitor"] =
"rbxassetid://72664649203050", ["monitor-check"] = "rbxassetid://86651948439229", ["monitor-cloud"] = "rbxassetid://85931096038318", ["monitor-cog"] =
"rbxassetid://94345128715799", ["monitor-dot"] = "rbxassetid://130394010063680", ["monitor-down"] = "rbxassetid://97466933743423", ["monitor-off"] =
"rbxassetid://74395526657953", ["monitor-pause"] = "rbxassetid://76002184067562", ["monitor-play"] = "rbxassetid://133018824306217", ["monitor-smartphone"] =
"rbxassetid://84335680433378", ["monitor-speaker"] = "rbxassetid://81744810060380", ["monitor-stop"] = "rbxassetid://98708958984757", ["monitor-up"] =
"rbxassetid://96035360858377", ["monitor-x"] = "rbxassetid://126265210441423", ["moon"] = "rbxassetid://83380517901735", ["moon-star"] =
"rbxassetid://82782200506348", ["motorbike"] = "rbxassetid://94580787368233", ["mountain"] = "rbxassetid://73269957566415", ["mountain-snow"] =
"rbxassetid://105315495740588", ["mouse"] = "rbxassetid://73096068864710", ["mouse-off"] = "rbxassetid://75267871697595", ["mouse-pointer"] =
"rbxassetid://72322454962935", ["mouse-pointer-2"] = "rbxassetid://117093892862228", ["mouse-pointer-2-off"] = "rbxassetid://104701076865632",
["mouse-pointer-ban"] = "rbxassetid://106849413057133", ["mouse-pointer-click"] = "rbxassetid://107150227368485", ["move"] = "rbxassetid://116138709011735",
["move-3d"] = "rbxassetid://103365982054003", ["move-diagonal"] = "rbxassetid://101433481954184", ["move-diagonal-2"] = "rbxassetid://117298577948096",
["move-down"] = "rbxassetid://70510115135583", ["move-down-left"] = "rbxassetid://102819433534567", ["move-down-right"] = "rbxassetid://101479760041877",
["move-horizontal"] = "rbxassetid://88513523439149", ["move-left"] = "rbxassetid://137614740247980", ["move-right"] = "rbxassetid://132455779472989",
["move-up"] = "rbxassetid://84505444262658", ["move-up-left"] = "rbxassetid://139079815540148", ["move-up-right"] = "rbxassetid://105885140592646",
["move-vertical"] = "rbxassetid://86234730730899", ["music"] = "rbxassetid://113343203848535", ["music-2"] = "rbxassetid://134397426600888", ["music-3"] =
"rbxassetid://94466120066498", ["music-4"] = "rbxassetid://132459323665838", ["navigation"] = "rbxassetid://79308213542922", ["navigation-2"] =
"rbxassetid://81889066747907", ["navigation-2-off"] = "rbxassetid://116569611780763", ["navigation-off"] = "rbxassetid://87003270290777", ["network"] =
"rbxassetid://127410729922644", ["newspaper"] = "rbxassetid://123479530460544", ["nfc"] = "rbxassetid://76822396542242", ["non-binary"] =
"rbxassetid://78442360386235", ["notebook"] = "rbxassetid://136132108664987", ["notebook-pen"] = "rbxassetid://140380614761023", ["notebook-tabs"] =
"rbxassetid://127371085570083", ["notebook-text"] = "rbxassetid://93061585217270", ["notepad-text"] = "rbxassetid://93404682958966", ["notepad-text-dashed"] =
"rbxassetid://135793446376219", ["nut"] = "rbxassetid://127146410705656", ["nut-off"] = "rbxassetid://78795397311573", ["octagon"] =
"rbxassetid://120803515514852", ["octagon-alert"] = "rbxassetid://140438367956051", ["octagon-minus"] = "rbxassetid://74720436795421", ["octagon-pause"] =
"rbxassetid://103161463909039", ["octagon-x"] = "rbxassetid://90498161006311", ["omega"] = "rbxassetid://70414080018786", ["option"] =
"rbxassetid://100776883894054", ["orbit"] = "rbxassetid://108926136860562", ["origami"] = "rbxassetid://136020626667101", ["package"] =
"rbxassetid://97261141732706", ["package-2"] = "rbxassetid://70394974762575", ["package-check"] = "rbxassetid://102374216055130", ["package-minus"] =
"rbxassetid://114492858789692", ["package-open"] = "rbxassetid://132890233237818", ["package-plus"] = "rbxassetid://129261988138366", ["package-search"] =
"rbxassetid://95465120894145", ["package-x"] = "rbxassetid://70818501607442", ["paint-bucket"] = "rbxassetid://124275586663284", ["paint-roller"] =
"rbxassetid://115248074358348", ["paintbrush"] = "rbxassetid://125572663700289", ["paintbrush-vertical"] = "rbxassetid://105151296591292", ["palette"] =
"rbxassetid://86350350950064", ["panda"] = "rbxassetid://132509022802512", ["panel-bottom"] = "rbxassetid://132127145048511", ["panel-bottom-close"] =
"rbxassetid://74287004071159", ["panel-bottom-dashed"] = "rbxassetid://131084651621603", ["panel-bottom-open"] = "rbxassetid://107768659586540", ["panel-left"]
= "rbxassetid://97419752870313", ["panel-left-close"] = "rbxassetid://126579818823552", ["panel-left-dashed"] = "rbxassetid://75536606374585",
["panel-left-open"] = "rbxassetid://111075816195767", ["panel-left-right-dashed"] = "rbxassetid://110100707973959", ["panel-right"] =
"rbxassetid://116365035443156", ["panel-right-close"] = "rbxassetid://139528655524132", ["panel-right-dashed"] = "rbxassetid://94959793877311",
["panel-right-open"] = "rbxassetid://118114419142794", ["panel-top"] = "rbxassetid://75838479462875", ["panel-top-bottom-dashed"] =
"rbxassetid://134737235653344", ["panel-top-close"] = "rbxassetid://83578325777808", ["panel-top-dashed"] = "rbxassetid://70522913169237", ["panel-top-open"] =
"rbxassetid://137959875507454", ["panels-left-bottom"] = "rbxassetid://72996856149149", ["panels-right-bottom"] = "rbxassetid://90659068960726",
["panels-top-left"] = "rbxassetid://79858853850600", ["paperclip"] = "rbxassetid://92088291163453", ["parentheses"] = "rbxassetid://78950955173096",
["parking-meter"] = "rbxassetid://84652733960568", ["party-popper"] = "rbxassetid://111626795712193", ["pause"] = "rbxassetid://74873705394436", ["paw-print"] =
 "rbxassetid://112218825427601", ["pc-case"] = "rbxassetid://122978648019101", ["pen"] = "rbxassetid://72037878096321", ["pen-line"] =
"rbxassetid://109108135755303", ["pen-off"] = "rbxassetid://84807123119438", ["pen-tool"] = "rbxassetid://106145404953445", ["pencil"] =
"rbxassetid://137986121120732", ["pencil-line"] = "rbxassetid://88392917053533", ["pencil-off"] = "rbxassetid://103330927652832", ["pencil-ruler"] =
"rbxassetid://110120288284597", ["pentagon"] = "rbxassetid://79184802179890", ["percent"] = "rbxassetid://130155041032013", ["person-standing"] =
"rbxassetid://125020872044147", ["philippine-peso"] = "rbxassetid://91173798254675", ["phone"] = "rbxassetid://128804946640049", ["phone-call"] =
"rbxassetid://70555587592860", ["phone-forwarded"] = "rbxassetid://113269614319737", ["phone-incoming"] = "rbxassetid://82863576359288", ["phone-missed"] =
"rbxassetid://130156165198376", ["phone-off"] = "rbxassetid://133318623553383", ["phone-outgoing"] = "rbxassetid://104576478735825", ["pi"] =
"rbxassetid://74936036243146", ["piano"] = "rbxassetid://85008880789520", ["pickaxe"] = "rbxassetid://105888023317688", ["picture-in-picture"] =
"rbxassetid://80579597835123", ["picture-in-picture-2"] = "rbxassetid://112803319544468", ["piggy-bank"] = "rbxassetid://79498575790721", ["pilcrow"] =
"rbxassetid://139512780392871", ["pilcrow-left"] = "rbxassetid://103803000849583", ["pilcrow-right"] = "rbxassetid://104881733911870", ["pill"] =
"rbxassetid://73280534813448", ["pill-bottle"] = "rbxassetid://118394692404597", ["pin"] = "rbxassetid://120978111007514", ["pin-off"] =
"rbxassetid://127696372451750", ["pipette"] = "rbxassetid://133167932934404", ["pizza"] = "rbxassetid://126964453193501", ["plane"] =
"rbxassetid://126985561580989", ["plane-landing"] = "rbxassetid://122555692211889", ["plane-takeoff"] = "rbxassetid://117179478829575", ["play"] =
"rbxassetid://135609604299893", ["plug"] = "rbxassetid://99782373064495", ["plug-2"] = "rbxassetid://97912386476366", ["plug-zap"] =
"rbxassetid://74506269884055", ["plus"] = "rbxassetid://111774323017047", ["pocket"] = "rbxassetid://136686762542964", ["pocket-knife"] =
"rbxassetid://134075428063965", ["podcast"] = "rbxassetid://109577075549215", ["pointer"] = "rbxassetid://92615117311099", ["pointer-off"] =
"rbxassetid://95488389312794", ["popcorn"] = "rbxassetid://139446511232750", ["popsicle"] = "rbxassetid://112696318077073", ["pound-sterling"] =
"rbxassetid://127482649469130", ["power"] = "rbxassetid://96479131758775", ["power-off"] = "rbxassetid://118768311012214", ["presentation"] =
"rbxassetid://106134583757890", ["printer"] = "rbxassetid://76080649734247", ["printer-check"] = "rbxassetid://130273549443689", ["projector"] =
"rbxassetid://103281856385283", ["proportions"] = "rbxassetid://130046855997237", ["puzzle"] = "rbxassetid://136837798892463", ["pyramid"] =
"rbxassetid://107811442374127", ["qr-code"] = "rbxassetid://105329945723350", ["quote"] = "rbxassetid://103271711590001", ["rabbit"] =
"rbxassetid://98580518804206", ["radar"] = "rbxassetid://138528222906635", ["radiation"] = "rbxassetid://104499586848433", ["radical"] =
"rbxassetid://132758286926047", ["radio"] = "rbxassetid://85611589536956", ["radio-receiver"] = "rbxassetid://129598303378835", ["radio-tower"] =
"rbxassetid://93958663130054", ["radius"] = "rbxassetid://89814505307129", ["rail-symbol"] = "rbxassetid://134295386306962", ["rainbow"] =
"rbxassetid://132488862841895", ["rat"] = "rbxassetid://127400975953159", ["ratio"] = "rbxassetid://126369423897295", ["receipt"] =
"rbxassetid://77877895901792", ["receipt-cent"] = "rbxassetid://91557573925201", ["receipt-euro"] = "rbxassetid://94015722210295", ["receipt-indian-rupee"] =
"rbxassetid://89718170439990", ["receipt-japanese-yen"] = "rbxassetid://132472560758851", ["receipt-pound-sterling"] = "rbxassetid://73934967569625",
["receipt-russian-ruble"] = "rbxassetid://105164576936853", ["receipt-swiss-franc"] = "rbxassetid://72503668620116", ["receipt-text"] =
"rbxassetid://138483536013737", ["receipt-turkish-lira"] = "rbxassetid://91950765836342", ["rectangle-circle"] = "rbxassetid://100642423153903",
["rectangle-ellipsis"] = "rbxassetid://112919953980965", ["rectangle-goggles"] = "rbxassetid://98605436666727", ["rectangle-horizontal"] =
"rbxassetid://90224199814966", ["rectangle-vertical"] = "rbxassetid://117277050590967", ["recycle"] = "rbxassetid://140417023381961", ["redo"] =
"rbxassetid://116150342119054", ["redo-2"] = "rbxassetid://70451039017914", ["redo-dot"] = "rbxassetid://94252981719732", ["refresh-ccw"] =
"rbxassetid://117913330389477", ["refresh-ccw-dot"] = "rbxassetid://106702246753270", ["refresh-cw"] = "rbxassetid://138133190015277", ["refresh-cw-off"] =
"rbxassetid://140179498843054", ["refrigerator"] = "rbxassetid://102614042652753", ["regex"] = "rbxassetid://100727200791841", ["remove-formatting"] =
"rbxassetid://112833162022628", ["repeat"] = "rbxassetid://121886242955173", ["repeat-1"] = "rbxassetid://130144534857095", ["repeat-2"] =
"rbxassetid://85927537182704", ["replace"] = "rbxassetid://128404082279430", ["replace-all"] = "rbxassetid://127862728198635", ["reply"] =
"rbxassetid://109788633497028", ["reply-all"] = "rbxassetid://71723137343562", ["rewind"] = "rbxassetid://95205297521988", ["ribbon"] =
"rbxassetid://94265331526851", ["rocket"] = "rbxassetid://87412317685854", ["rocking-chair"] = "rbxassetid://110420269495360", ["roller-coaster"] =
"rbxassetid://112426178972099", ["rose"] = "rbxassetid://126336840238769", ["rotate-3d"] = "rbxassetid://76300551576392", ["rotate-ccw"] =
"rbxassetid://110116685948665", ["rotate-ccw-key"] = "rbxassetid://74976035240976", ["rotate-ccw-square"] = "rbxassetid://90515853170424", ["rotate-cw"] =
"rbxassetid://84183336178654", ["rotate-cw-square"] = "rbxassetid://77095448159303", ["route"] = "rbxassetid://89968303228953", ["route-off"] =
"rbxassetid://106350402024079", ["router"] = "rbxassetid://102130331994471", ["rows-2"] = "rbxassetid://112556185960101", ["rows-3"] =
"rbxassetid://117215586961375", ["rows-4"] = "rbxassetid://125646021959055", ["rss"] = "rbxassetid://131789058984793", ["ruler"] =
"rbxassetid://81432445547423", ["ruler-dimension-line"] = "rbxassetid://70673861371412", ["russian-ruble"] = "rbxassetid://126357936542156", ["sailboat"] =
"rbxassetid://87110567187540", ["salad"] = "rbxassetid://128864507821603", ["sandwich"] = "rbxassetid://104573187458917", ["satellite"] =
"rbxassetid://134967053164645", ["satellite-dish"] = "rbxassetid://136742443888305", ["saudi-riyal"] = "rbxassetid://102282769104635", ["save"] =
"rbxassetid://126116963775616", ["save-all"] = "rbxassetid://116946975799440", ["save-off"] = "rbxassetid://87085435778560", ["scale"] =
"rbxassetid://108203682317477", ["scale-3d"] = "rbxassetid://72414199620352", ["scaling"] = "rbxassetid://122360365318466", ["scan"] =
"rbxassetid://123104789658180", ["scan-barcode"] = "rbxassetid://96889457154761", ["scan-eye"] = "rbxassetid://99244790601968", ["scan-face"] =
"rbxassetid://109959345069668", ["scan-heart"] = "rbxassetid://106280819776142", ["scan-line"] = "rbxassetid://126544908146540", ["scan-qr-code"] =
"rbxassetid://105409149549927", ["scan-search"] = "rbxassetid://80009010551347", ["scan-text"] = "rbxassetid://73702396787766", ["school"] =
"rbxassetid://76351530290068", ["scissors"] = "rbxassetid://118665510911274", ["scissors-line-dashed"] = "rbxassetid://122237447974173", ["screen-share"] =
"rbxassetid://85137895705653", ["screen-share-off"] = "rbxassetid://107677572669805", ["scroll"] = "rbxassetid://74072101474951", ["scroll-text"] =
"rbxassetid://97321022666868", ["search"] = "rbxassetid://121018724060431", ["search-check"] = "rbxassetid://75442076191356", ["search-code"] =
"rbxassetid://117114794592802", ["search-slash"] = "rbxassetid://96483932261041", ["search-x"] = "rbxassetid://137319957522951", ["section"] =
"rbxassetid://91732188298948", ["send"] = "rbxassetid://127751956873796", ["send-horizontal"] = "rbxassetid://111734392411664", ["send-to-back"] =
"rbxassetid://75340312862253", ["separator-horizontal"] = "rbxassetid://84864453699927", ["separator-vertical"] = "rbxassetid://84031801478581", ["server"] =
"rbxassetid://92188766517878", ["server-cog"] = "rbxassetid://138470287250966", ["server-crash"] = "rbxassetid://132810618000212", ["server-off"] =
"rbxassetid://114048751507723", ["settings"] = "rbxassetid://80758916183665", ["settings-2"] = "rbxassetid://135684703553372", ["shapes"] =
"rbxassetid://129989433311409", ["share"] = "rbxassetid://87340985053299", ["share-2"] = "rbxassetid://71210767962065", ["sheet"] =
"rbxassetid://134902122480171", ["shell"] = "rbxassetid://140212943563599", ["shield"] = "rbxassetid://110987169760162", ["shield-alert"] =
"rbxassetid://114995877719925", ["shield-ban"] = "rbxassetid://108765041044649", ["shield-check"] = "rbxassetid://87354736164608", ["shield-ellipsis"] =
"rbxassetid://114794739892123", ["shield-half"] = "rbxassetid://117842634172647", ["shield-minus"] = "rbxassetid://89965059528921", ["shield-off"] =
"rbxassetid://133426959132690", ["shield-plus"] = "rbxassetid://100664857995498", ["shield-question-mark"] = "rbxassetid://135722075265150", ["shield-user"] =
"rbxassetid://124832775645347", ["shield-x"] = "rbxassetid://73370117343811", ["ship"] = "rbxassetid://83995100553930", ["ship-wheel"] =
"rbxassetid://130797795829448", ["shirt"] = "rbxassetid://106579555405966", ["shopping-bag"] = "rbxassetid://71885477293226", ["shopping-basket"] =
"rbxassetid://138646411956433", ["shopping-cart"] = "rbxassetid://128420521375441", ["shovel"] = "rbxassetid://102465000512056", ["shower-head"] =
"rbxassetid://75884944024117", ["shredder"] = "rbxassetid://122125164414463", ["shrimp"] = "rbxassetid://102625900815307", ["shrink"] =
"rbxassetid://90953687918880", ["shrub"] = "rbxassetid://127326280714343", ["shuffle"] = "rbxassetid://132382786975101", ["sigma"] =
"rbxassetid://126884244870899", ["signal"] = "rbxassetid://78424889355261", ["signal-high"] = "rbxassetid://130436670012270", ["signal-low"] =
"rbxassetid://73674683500458", ["signal-medium"] = "rbxassetid://125003021367019", ["signal-zero"] = "rbxassetid://130045332414754", ["signature"] =
"rbxassetid://114402748013000", ["signpost"] = "rbxassetid://106584743791433", ["signpost-big"] = "rbxassetid://115780185675001", ["siren"] =
"rbxassetid://134210267818039", ["skip-back"] = "rbxassetid://70466132711334", ["skip-forward"] = "rbxassetid://124844823753990", ["skull"] =
"rbxassetid://137726256442333", ["slack"] = "rbxassetid://96089719516736", ["slash"] = "rbxassetid://117792185664263", ["slice"] =
"rbxassetid://95810504278179", ["sliders-horizontal"] = "rbxassetid://85538382643347", ["sliders-vertical"] = "rbxassetid://101190569086853", ["smartphone"] =
"rbxassetid://96623008834511", ["smartphone-charging"] = "rbxassetid://102837532613995", ["smartphone-nfc"] = "rbxassetid://82326425754446", ["smile"] =
"rbxassetid://105880397565283", ["smile-plus"] = "rbxassetid://131981881472144", ["snail"] = "rbxassetid://70904536548363", ["snowflake"] =
"rbxassetid://101235206534566", ["soap-dispenser-droplet"] = "rbxassetid://77258480479465", ["sofa"] = "rbxassetid://114427687218324", ["solar-panel"] =
"rbxassetid://132448188047921", ["soup"] = "rbxassetid://115092551871618", ["space"] = "rbxassetid://87072088914178", ["spade"] =
"rbxassetid://131444449466462", ["sparkle"] = "rbxassetid://111044800239623", ["sparkles"] = "rbxassetid://138635884129147", ["speaker"] =
"rbxassetid://96227183003618", ["speech"] = "rbxassetid://87013139446349", ["spell-check"] = "rbxassetid://91913483031334", ["spell-check-2"] =
"rbxassetid://81556731785534", ["spline"] = "rbxassetid://129406685807412", ["spline-pointer"] = "rbxassetid://84842840956804", ["split"] =
"rbxassetid://105112438805988", ["spool"] = "rbxassetid://124541981347743", ["spotlight"] = "rbxassetid://77571742539344", ["spray-can"] =
"rbxassetid://128372039366326", ["sprout"] = "rbxassetid://100091687832508", ["square"] = "rbxassetid://86304921356806", ["square-activity"] =
"rbxassetid://89496630185293", ["square-arrow-down"] = "rbxassetid://135962519626588", ["square-arrow-down-left"] = "rbxassetid://108194680296901",
["square-arrow-down-right"] = "rbxassetid://99403846801050", ["square-arrow-left"] = "rbxassetid://111671474549238", ["square-arrow-out-down-left"] =
"rbxassetid://125714881756353", ["square-arrow-out-down-right"] = "rbxassetid://89971003001390", ["square-arrow-out-up-left"] = "rbxassetid://103759986579087",
["square-arrow-out-up-right"] = "rbxassetid://91221896066807", ["square-arrow-right"] = "rbxassetid://113920471701361", ["square-arrow-up"] =
"rbxassetid://106998604646718", ["square-arrow-up-left"] = "rbxassetid://112424670290693", ["square-arrow-up-right"] = "rbxassetid://76602291406940",
["square-asterisk"] = "rbxassetid://89186832353625", ["square-bottom-dashed-scissors"] = "rbxassetid://79076980104803", ["square-chart-gantt"] =
"rbxassetid://104034017316411", ["square-check"] = "rbxassetid://134682053539509", ["square-check-big"] = "rbxassetid://115320390907184",
["square-chevron-down"] = "rbxassetid://91032307924592", ["square-chevron-left"] = "rbxassetid://73143404829510", ["square-chevron-right"] =
"rbxassetid://90612077729930", ["square-chevron-up"] = "rbxassetid://85565910197337", ["square-code"] = "rbxassetid://81604576616881", ["square-dashed"] =
"rbxassetid://136905537847606", ["square-dashed-bottom"] = "rbxassetid://101102319625624", ["square-dashed-bottom-code"] = "rbxassetid://100354801563230",
["square-dashed-kanban"] = "rbxassetid://90388067649847", ["square-dashed-mouse-pointer"] = "rbxassetid://121016142178467", ["square-dashed-top-solid"] =
"rbxassetid://117157577548540", ["square-divide"] = "rbxassetid://99894657101970", ["square-dot"] = "rbxassetid://116613421354866", ["square-equal"] =
"rbxassetid://110283363706707", ["square-function"] = "rbxassetid://86075219551088", ["square-kanban"] = "rbxassetid://114537101260131", ["square-library"] =
"rbxassetid://73810931222081", ["square-m"] = "rbxassetid://117662700410577", ["square-menu"] = "rbxassetid://104067089444415", ["square-minus"] =
"rbxassetid://116764432015770", ["square-mouse-pointer"] = "rbxassetid://76141850603920", ["square-parking"] = "rbxassetid://133116656122387",
["square-parking-off"] = "rbxassetid://100857293535141", ["square-pause"] = "rbxassetid://86608552787615", ["square-pen"] = "rbxassetid://120239476110475",
["square-percent"] = "rbxassetid://87111930314567", ["square-pi"] = "rbxassetid://75383328781618", ["square-pilcrow"] = "rbxassetid://131854284699367",
["square-play"] = "rbxassetid://108186325238481", ["square-plus"] = "rbxassetid://114713264461873", ["square-power"] = "rbxassetid://129240437805187",
["square-radical"] = "rbxassetid://132645931868292", ["square-round-corner"] = "rbxassetid://104592745113567", ["square-scissors"] =
"rbxassetid://110601255612411", ["square-sigma"] = "rbxassetid://113231244246816", ["square-slash"] = "rbxassetid://105477013908757",
["square-split-horizontal"] = "rbxassetid://76095370148660", ["square-split-vertical"] = "rbxassetid://88589192032058", ["square-square"] =
"rbxassetid://136555087357875", ["square-stack"] = "rbxassetid://100463396619394", ["square-star"] = "rbxassetid://94506958703720", ["square-stop"] =
"rbxassetid://80018708472943", ["square-terminal"] = "rbxassetid://83969264476798", ["square-user"] = "rbxassetid://70771214183445", ["square-user-round"] =
"rbxassetid://86484997229302", ["square-x"] = "rbxassetid://125136183850190", ["squares-exclude"] = "rbxassetid://102345385822324", ["squares-intersect"] =
"rbxassetid://120869602570119", ["squares-subtract"] = "rbxassetid://131484650948795", ["squares-unite"] = "rbxassetid://96673080107843", ["squircle"] =
"rbxassetid://82426632573807", ["squircle-dashed"] = "rbxassetid://129936702532522", ["squirrel"] = "rbxassetid://112864252085343", ["stamp"] =
"rbxassetid://92370779813368", ["star"] = "rbxassetid://136141469398409", ["star-half"] = "rbxassetid://117449275562979", ["star-off"] =
"rbxassetid://75742832732503", ["step-back"] = "rbxassetid://108672750005121", ["step-forward"] = "rbxassetid://126131872136145", ["stethoscope"] =
"rbxassetid://122331031702148", ["sticker"] = "rbxassetid://79938203791608", ["sticky-note"] = "rbxassetid://111894074643919", ["store"] =
"rbxassetid://90338129673705", ["stretch-horizontal"] = "rbxassetid://87665042192343", ["stretch-vertical"] = "rbxassetid://95265463417122", ["strikethrough"] =
 "rbxassetid://103417324549613", ["subscript"] = "rbxassetid://74553514785183", ["sun"] = "rbxassetid://110150589884127", ["sun-dim"] =
"rbxassetid://129141645592715", ["sun-medium"] = "rbxassetid://130278807964710", ["sun-moon"] = "rbxassetid://75752898854559", ["sun-snow"] =
"rbxassetid://112791898014579", ["sunrise"] = "rbxassetid://134705665494098", ["sunset"] = "rbxassetid://75904872203588", ["superscript"] =
"rbxassetid://96887696590118", ["swatch-book"] = "rbxassetid://126786244872453", ["swiss-franc"] = "rbxassetid://113497920041625", ["switch-camera"] =
"rbxassetid://76841154349737", ["sword"] = "rbxassetid://124448418211665", ["swords"] = "rbxassetid://81872698913435", ["syringe"] =
"rbxassetid://123891270479254", ["table"] = "rbxassetid://109109148250737", ["table-2"] = "rbxassetid://95751552281545", ["table-cells-merge"] =
"rbxassetid://95363715175258", ["table-cells-split"] = "rbxassetid://114799086088649", ["table-columns-split"] = "rbxassetid://111011625447949",
["table-of-contents"] = "rbxassetid://135044763275414", ["table-properties"] = "rbxassetid://125062886015372", ["table-rows-split"] =
"rbxassetid://96443733673997", ["tablet"] = "rbxassetid://128403991264386", ["tablet-smartphone"] = "rbxassetid://133680859813404", ["tablets"] =
"rbxassetid://80835787970735", ["tag"] = "rbxassetid://129104970103940", ["tags"] = "rbxassetid://107179263080798", ["tally-1"] =
"rbxassetid://115301298241643", ["tally-2"] = "rbxassetid://110363186864027", ["tally-3"] = "rbxassetid://97655344572540", ["tally-4"] =
"rbxassetid://102633494371890", ["tally-5"] = "rbxassetid://88031817475886", ["tangent"] = "rbxassetid://123263132981724", ["target"] =
"rbxassetid://87563802520297", ["telescope"] = "rbxassetid://91755049143647", ["tent"] = "rbxassetid://109779587826330", ["tent-tree"] =
"rbxassetid://76698322463977", ["terminal"] = "rbxassetid://106783148545356", ["test-tube"] = "rbxassetid://98801015650164", ["test-tube-diagonal"] =
"rbxassetid://75662704378840", ["test-tubes"] = "rbxassetid://92555361447433", ["text-align-center"] = "rbxassetid://84051028246390", ["text-align-end"] =
"rbxassetid://130041738343555", ["text-align-justify"] = "rbxassetid://80279880143030", ["text-align-start"] = "rbxassetid://134489585487649", ["text-cursor"] =
 "rbxassetid://115984654447300", ["text-cursor-input"] = "rbxassetid://107551944047171", ["text-initial"] = "rbxassetid://129458097472087", ["text-quote"] =
"rbxassetid://139278366448736", ["text-search"] = "rbxassetid://92345384671606", ["text-select"] = "rbxassetid://117087320884956", ["text-wrap"] =
"rbxassetid://114804318314018", ["theater"] = "rbxassetid://108558145549163", ["thermometer"] = "rbxassetid://106546011492311", ["thermometer-snowflake"] =
"rbxassetid://121876188028425", ["thermometer-sun"] = "rbxassetid://106693240074310", ["thumbs-down"] = "rbxassetid://87794009914015", ["thumbs-up"] =
"rbxassetid://111137070767020", ["ticket"] = "rbxassetid://126527071492145", ["ticket-check"] = "rbxassetid://105428777212507", ["ticket-minus"] =
"rbxassetid://78966299769328", ["ticket-percent"] = "rbxassetid://80834774406405", ["ticket-plus"] = "rbxassetid://110086734392189", ["ticket-slash"] =
"rbxassetid://89045681172265", ["ticket-x"] = "rbxassetid://88674114109926", ["tickets"] = "rbxassetid://135268612687833", ["tickets-plane"] =
"rbxassetid://100367018248695", ["timer"] = "rbxassetid://85473888890506", ["timer-off"] = "rbxassetid://110916370767271", ["timer-reset"] =
"rbxassetid://110052125369932", ["toggle-left"] = "rbxassetid://85887872573050", ["toggle-right"] = "rbxassetid://90411952142550", ["toilet"] =
"rbxassetid://80930782432931", ["tool-case"] = "rbxassetid://87533537832522", ["tornado"] = "rbxassetid://88358291515768", ["torus"] =
"rbxassetid://70855707283051", ["touchpad"] = "rbxassetid://74882354908014", ["touchpad-off"] = "rbxassetid://78784008075456", ["tower-control"] =
"rbxassetid://95937619060532", ["toy-brick"] = "rbxassetid://86293483924633", ["tractor"] = "rbxassetid://103376704722051", ["traffic-cone"] =
"rbxassetid://74110220470369", ["train-front"] = "rbxassetid://125237934215370", ["train-front-tunnel"] = "rbxassetid://105194827005114", ["train-track"] =
"rbxassetid://77451032453723", ["tram-front"] = "rbxassetid://93315182364998", ["transgender"] = "rbxassetid://135530817673639", ["trash"] =
"rbxassetid://106723740584310", ["trash-2"] = "rbxassetid://109843431391323", ["tree-deciduous"] = "rbxassetid://123124389219004", ["tree-palm"] =
"rbxassetid://103846705893963", ["tree-pine"] = "rbxassetid://124662547202594", ["trees"] = "rbxassetid://121203841375919", ["trello"] =
"rbxassetid://130987241149527", ["trending-down"] = "rbxassetid://139309232226438", ["trending-up"] = "rbxassetid://81819858538839", ["trending-up-down"] =
"rbxassetid://85083293981691", ["triangle"] = "rbxassetid://126330486745540", ["triangle-alert"] = "rbxassetid://125920361880643", ["triangle-dashed"] =
"rbxassetid://124324079103935", ["triangle-right"] = "rbxassetid://116930791412791", ["trophy"] = "rbxassetid://131545003268773", ["truck"] =
"rbxassetid://86662707764771", ["truck-electric"] = "rbxassetid://111873446387359", ["turkish-lira"] = "rbxassetid://114589876174070", ["turntable"] =
"rbxassetid://129870346487856", ["turtle"] = "rbxassetid://118295081560334", ["tv"] = "rbxassetid://135687724791776", ["tv-minimal"] =
"rbxassetid://100382201729427", ["tv-minimal-play"] = "rbxassetid://99201833426972", ["twitch"] = "rbxassetid://71383308134888", ["twitter"] =
"rbxassetid://88791703276842", ["type"] = "rbxassetid://133543553793564", ["type-outline"] = "rbxassetid://80108627791690", ["umbrella"] =
"rbxassetid://127502210274589", ["umbrella-off"] = "rbxassetid://72395143739955", ["underline"] = "rbxassetid://123709229216544", ["undo"] =
"rbxassetid://111258459077271", ["undo-2"] = "rbxassetid://113885292059932", ["undo-dot"] = "rbxassetid://132055277744844", ["unfold-horizontal"] =
"rbxassetid://117128358526398", ["unfold-vertical"] = "rbxassetid://116593025265499", ["ungroup"] = "rbxassetid://106674800451003", ["university"] =
"rbxassetid://84652528263642", ["unlink"] = "rbxassetid://139835795227752", ["unlink-2"] = "rbxassetid://128131898892572", ["unplug"] =
"rbxassetid://90171381619874", ["upload"] = "rbxassetid://138212042425501", ["usb"] = "rbxassetid://117230058949613", ["user"] = "rbxassetid://81589895647169",
["user-check"] = "rbxassetid://81775205032725", ["user-cog"] = "rbxassetid://92795491530865", ["user-lock"] = "rbxassetid://78892639693821", ["user-minus"] =
"rbxassetid://126976941957511", ["user-pen"] = "rbxassetid://87445472574836", ["user-plus"] = "rbxassetid://118514469915884", ["user-round"] =
"rbxassetid://136485052187963", ["user-round-check"] = "rbxassetid://118794737621941", ["user-round-cog"] = "rbxassetid://78239503290053", ["user-round-minus"]
= "rbxassetid://98944176636447", ["user-round-pen"] = "rbxassetid://108155244324878", ["user-round-plus"] = "rbxassetid://113301899567470",
["user-round-search"] = "rbxassetid://71565774381870", ["user-round-x"] = "rbxassetid://122367980560930", ["user-search"] = "rbxassetid://101335649828115",
["user-star"] = "rbxassetid://98777846316000", ["user-x"] = "rbxassetid://139748155894754", ["users"] = "rbxassetid://115398113982385", ["users-round"] =
"rbxassetid://103005444008339", ["utensils"] = "rbxassetid://139952569804235", ["utensils-crossed"] = "rbxassetid://109520762270383", ["utility-pole"] =
"rbxassetid://101965541238242", ["variable"] = "rbxassetid://104743088438151", ["vault"] = "rbxassetid://108049164599845", ["vector-square"] =
"rbxassetid://86713728565344", ["vegan"] = "rbxassetid://119489190688082", ["venetian-mask"] = "rbxassetid://102636443033920", ["venus"] =
"rbxassetid://82891342220859", ["venus-and-mars"] = "rbxassetid://120227752103771", ["vibrate"] = "rbxassetid://108330910738733", ["vibrate-off"] =
"rbxassetid://113446447326246", ["video"] = "rbxassetid://107587444636945", ["video-off"] = "rbxassetid://132239189859305", ["videotape"] =
"rbxassetid://114816894323398", ["view"] = "rbxassetid://118717253976805", ["voicemail"] = "rbxassetid://134313454010227", ["volleyball"] =
"rbxassetid://83889351124153", ["volume"] = "rbxassetid://103236289817396", ["volume-1"] = "rbxassetid://98514588731639", ["volume-2"] =
"rbxassetid://89344380902620", ["volume-off"] = "rbxassetid://103047478058767", ["volume-x"] = "rbxassetid://139252359189540", ["vote"] =
"rbxassetid://89409762851246", ["wallet"] = "rbxassetid://132331555762628", ["wallet-cards"] = "rbxassetid://129728715308337", ["wallet-minimal"] =
"rbxassetid://137800448816116", ["wallpaper"] = "rbxassetid://74682121235494", ["wand"] = "rbxassetid://114580617777835", ["wand-sparkles"] =
"rbxassetid://82546429942392", ["warehouse"] = "rbxassetid://78388887451080", ["washing-machine"] = "rbxassetid://104194127573858", ["watch"] =
"rbxassetid://130544621618405", ["waves"] = "rbxassetid://96340135183647", ["waves-ladder"] = "rbxassetid://101808619355514", ["waypoints"] =
"rbxassetid://102450133666017", ["webcam"] = "rbxassetid://104148487911129", ["webhook"] = "rbxassetid://112812457747322", ["webhook-off"] =
"rbxassetid://96370548093471", ["weight"] = "rbxassetid://103860559844854", ["wheat"] = "rbxassetid://85261952080359", ["wheat-off"] =
"rbxassetid://133294844612307", ["whole-word"] = "rbxassetid://90111083954485", ["wifi"] = "rbxassetid://104669375183960", ["wifi-cog"] =
"rbxassetid://110500263326209", ["wifi-high"] = "rbxassetid://81954601342139", ["wifi-low"] = "rbxassetid://138217335635913", ["wifi-off"] =
"rbxassetid://74113634330106", ["wifi-pen"] = "rbxassetid://91290205064712", ["wifi-sync"] = "rbxassetid://84043971055177", ["wifi-zero"] =
"rbxassetid://124286465246123", ["wind"] = "rbxassetid://114551690399915", ["wind-arrow-down"] = "rbxassetid://127753987414870", ["wine"] =
"rbxassetid://115743721332829", ["wine-off"] = "rbxassetid://108294164302317", ["workflow"] = "rbxassetid://99186544029189", ["worm"] =
"rbxassetid://115752311548091", ["wrench"] = "rbxassetid://112148279212860", ["x"] = "rbxassetid://110786993356448", ["youtube"] =
"rbxassetid://123663668456341", ["zap"] = "rbxassetid://130551565616516", ["zap-off"] = "rbxassetid://81385483183652", ["zoom-in"] =
"rbxassetid://127956924984803", ["zoom-out"] = "rbxassetid://108334162607319"}

core.resolveIcon = function(iconValue, fallbackKey)
    if type(iconValue) ~= "string" or iconValue == "" then
        return core.iconMap[fallbackKey] or core.iconMap["code"]
    end

    if iconValue:match("^rbxassetid://") or iconValue:match("^rbxasset://") or iconValue:match("^http") then
        return iconValue
    end

    return core.iconMap[iconValue] or core.iconMap[fallbackKey] or core.iconMap["code"]
end

core.themes = {
    dark = {
        MainBG = Color3.fromRGB(24, 24, 26),
        HeaderBG = Color3.fromRGB(15, 15, 15),
        Stroke = Color3.fromRGB(55, 55, 60),
        ButtonBG = Color3.fromRGB(36, 36, 40),
        SectionBG = Color3.fromRGB(30, 30, 33),
        Accent = Color3.fromRGB(140, 140, 140),
        IconCl = Color3.fromRGB(200, 200, 200),
        StrokeUi = true
    },

    neon = {
        MainBG = Color3.fromRGB(15, 12, 22),
        HeaderBG = Color3.fromRGB(8, 6, 12),
        Stroke = Color3.fromRGB(0, 255, 204),
        ButtonBG = Color3.fromRGB(28, 22, 40),
        SectionBG = Color3.fromRGB(22, 17, 32),
        Accent = Color3.fromRGB(255, 0, 127),
        IconCl = Color3.fromRGB(0, 255, 204),
        StrokeUi = true
    },

    ocean = {
        MainBG = Color3.fromRGB(12, 22, 32),
        HeaderBG = Color3.fromRGB(6, 12, 18),
        Stroke = Color3.fromRGB(0, 150, 255),
        ButtonBG = Color3.fromRGB(20, 36, 52),
        SectionBG = Color3.fromRGB(16, 28, 42),
        Accent = Color3.fromRGB(0, 200, 255),
        IconCl = Color3.fromRGB(0, 200, 255),
        StrokeUi = true
    },

    crimson = {
        MainBG = Color3.fromRGB(24, 14, 14),
        HeaderBG = Color3.fromRGB(14, 6, 6),
        Stroke = Color3.fromRGB(180, 30, 30),
        ButtonBG = Color3.fromRGB(40, 20, 20),
        SectionBG = Color3.fromRGB(32, 16, 16),
        Accent = Color3.fromRGB(255, 50, 50),
        IconCl = Color3.fromRGB(255, 50, 50),
        StrokeUi = true
    },

    golden = {
        MainBG = Color3.fromRGB(24, 22, 18),
        HeaderBG = Color3.fromRGB(16, 14, 12),
        Stroke = Color3.fromRGB(40, 35, 30),
        ButtonBG = Color3.fromRGB(36, 30, 25),
        SectionBG = Color3.fromRGB(33, 28, 24),
        Accent = Color3.fromRGB(255, 215, 0),
        IconCl = Color3.fromRGB(255, 215, 0),
        StrokeUi = true
    },

    light = {
        MainBG = Color3.fromRGB(125, 125, 130),
        HeaderBG = Color3.fromRGB(95, 95, 100),
        Stroke = Color3.fromRGB(180, 180, 185),
        ButtonBG = Color3.fromRGB(145, 145, 150),
        SectionBG = Color3.fromRGB(110, 110, 115),
        Accent = Color3.fromRGB(245, 245, 245),
        IconCl = Color3.fromRGB(95, 95, 100),
        StrokeUi = true
    },

    fire = {
        MainBG = Color3.fromRGB(25, 10, 5),
        HeaderBG = Color3.fromRGB(15, 5, 2),
        Stroke = Color3.fromRGB(255, 69, 0),
        ButtonBG = Color3.fromRGB(45, 18, 10),
        SectionBG = Color3.fromRGB(35, 14, 8),
        Accent = Color3.fromRGB(255, 140, 0),
        IconCl = Color3.fromRGB(255, 140, 0),
        StrokeUi = true
    }
}

function library:CreateTheme(cfg)
    cfg = cfg or {}
    local name = cfg.name or cfg.Name or "custom"
    local useStrokeUi = true
    if cfg.StrokeUi ~= nil then useStrokeUi = cfg.StrokeUi elseif cfg.StrokeEnabled ~= nil then useStrokeUi = cfg.StrokeEnabled end
    local themeData = {
        MainBG = cfg.MainBG or Color3.fromRGB(24, 24, 26),
        HeaderBG = cfg.HeaderBG or cfg.MainBG or Color3.fromRGB(15, 15, 15),
        Stroke = cfg.Stroke or Color3.fromRGB(55, 55, 60),
        ButtonBG = cfg.ButtonBG or Color3.fromRGB(36, 36, 40),
        SectionBG = cfg.SectionBG or Color3.fromRGB(30, 30, 33),
        Accent = cfg.Accent or Color3.fromRGB(140, 140, 140),
        IconCl = cfg.IconCl or Color3.fromRGB(200, 200, 200),
        StrokeUi = useStrokeUi
    }

    core.themes[name:lower()] = themeData
    core.themes[name] = themeData
    return themeData
end

core.ScreenGui = Instance.new("ScreenGui")
core.ScreenGui.Name = "Fireui"
core.ScreenGui.ResetOnSpawn = false
core.ScreenGui.IgnoreGuiInset = true
core.ScreenGui.Parent = core.PlayerGui
core.NotifContainer = Instance.new("Frame", core.ScreenGui)
core.NotifContainer.Name = "NotifContainer"
core.NotifContainer.Size = UDim2.new(0, 250, 1, -20)
core.NotifContainer.Position = UDim2.new(1, -260, 0, 10)
core.NotifContainer.BackgroundTransparency = 1
core.notifLayout = Instance.new("UIListLayout", core.NotifContainer)
core.notifLayout.FillDirection = Enum.FillDirection.Vertical
core.notifLayout.SortOrder = Enum.SortOrder.LayoutOrder
core.notifLayout.VerticalAlignment = Enum.VerticalAlignment.Top
core.notifLayout.Padding = UDim.new(0, 8)
function library:Notification(notifOptions)
    notifOptions = notifOptions or {}
    local title = notifOptions.title or "Notification"
    local desc = notifOptions.desc or ""
    local duration = notifOptions.duration or 5
    local currentTheme = library.CurrentTheme or core.themes.dark
    local notifHolder = Instance.new("Frame", core.NotifContainer)
    notifHolder.Name = "NotifHolder"
    notifHolder.Size = UDim2.new(1, 0, 0, 0)
    notifHolder.BackgroundTransparency = 1
    notifHolder.BorderSizePixel = 0
    notifHolder.ClipsDescendants = false
    notifHolder.AutomaticSize = Enum.AutomaticSize.Y
    local notifFrame = Instance.new("Frame", notifHolder)
    notifFrame.Name = "Notif"
    notifFrame.Size = UDim2.new(1, 0, 0, 0)
    notifFrame.Position = UDim2.new(1, 20, 0, 0)
    notifFrame.BackgroundColor3 = currentTheme.MainBG
    notifFrame.BackgroundTransparency = 1
    notifFrame.BorderSizePixel = 0
    notifFrame.ClipsDescendants = true
    notifFrame.AutomaticSize = Enum.AutomaticSize.Y
    local nCorner = Instance.new("UICorner", notifFrame)
    nCorner.CornerRadius = UDim.new(0, 8)
    local nStroke = Instance.new("UIStroke", notifFrame)
    nStroke.Color = currentTheme.Stroke
    nStroke.Thickness = 1.5
    nStroke.Transparency = 1
    nStroke.Enabled = currentTheme.StrokeUi ~= false
    local nPad = Instance.new("UIPadding", notifFrame)
    nPad.PaddingLeft = UDim.new(0, 10)
    nPad.PaddingRight = UDim.new(0, 10)
    nPad.PaddingTop = UDim.new(0, 8)
    nPad.PaddingBottom = UDim.new(0, 8)
    local iconValue = notifOptions.icon or notifOptions.Icon or notifOptions.Image or notifOptions.image
    local hasIcon = iconValue ~= nil and iconValue ~= ""
    local iconLabel = nil
    if hasIcon then
        iconLabel = Instance.new("ImageLabel", notifFrame)
        iconLabel.Name = "NotifIcon"
        iconLabel.Size = UDim2.new(0, 18, 0, 18)
        iconLabel.Position = UDim2.new(0, 0, 0, 0)
        iconLabel.BackgroundTransparency = 1
        iconLabel.Image = core.resolveIcon(iconValue, "info")
        iconLabel.ImageColor3 = currentTheme.IconCl
        iconLabel.ImageTransparency = 1
    end

    local titleLabel = Instance.new("TextLabel", notifFrame)
    if hasIcon then
        titleLabel.Size = UDim2.new(1, -24, 0, 18)
        titleLabel.Position = UDim2.new(0, 24, 0, 0)
    else
        titleLabel.Size = UDim2.new(1, 0, 0, 18)
        titleLabel.Position = UDim2.new(0, 0, 0, 0)
    end

    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = title
    titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = 13
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.TextTransparency = 1
    local descLabel = Instance.new("TextLabel", notifFrame)
    descLabel.Size = UDim2.new(1, 0, 0, 0)
    descLabel.Position = UDim2.new(0, 0, 0, 20)
    descLabel.BackgroundTransparency = 1
    descLabel.Text = desc
    descLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
    descLabel.Font = Enum.Font.Gotham
    descLabel.TextSize = 11
    descLabel.TextXAlignment = Enum.TextXAlignment.Left
    descLabel.TextWrapped = true
    descLabel.AutomaticSize = Enum.AutomaticSize.Y
    descLabel.TextTransparency = 1
    local function tween(obj, info, prop)
        return core.TweenService:Create(obj, info, prop)
    end

    local infoIn = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local showTween = tween(notifFrame, infoIn, {Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.1})
    tween(nStroke, infoIn, {Transparency = 0}):Play()
    tween(titleLabel, infoIn, {TextTransparency = 0}):Play()
    tween(descLabel, infoIn, {TextTransparency = 0}):Play()
    if iconLabel then tween(iconLabel, infoIn, {ImageTransparency = 0}):Play() end
    showTween:Play()
    showTween.Completed:Connect(function()
        task.delay(duration, function()
            local infoOut = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            local t1 = tween(notifFrame, infoOut, {BackgroundTransparency = 1})
            tween(nStroke, infoOut, {Transparency = 1}):Play()
            tween(titleLabel, infoOut, {TextTransparency = 1}):Play()
            tween(descLabel, infoOut, {TextTransparency = 1}):Play()
            if iconLabel then tween(iconLabel, infoOut, {ImageTransparency = 1}):Play() end
            t1:Play()
            t1.Completed:Connect(function()
                notifHolder:Destroy()
            end)
        end)
    end)
end

function library:window(options)
    options = options or {}
    local winState = {}
    winState.windowTitle = options.title or "library ui"
    winState.windowDesc = options.desc or "Fireui v1.0"
    winState.windowIcon = core.resolveIcon(options.icon, "code")
    winState.bgTrans = options.transparent or 0
    winState.selectedTheme = options.theme or "dark"
    winState.currentTheme = core.themes[winState.selectedTheme:lower()] or core.themes.dark
    library.CurrentTheme = winState.currentTheme
    winState.useStrokeUi = true
    if winState.currentTheme.StrokeUi ~= nil then winState.useStrokeUi = winState.currentTheme.StrokeUi end
    if options.StrokeUi ~= nil then winState.useStrokeUi = options.StrokeUi end
    if options.StrokeEnabled ~= nil then winState.useStrokeUi = options.StrokeEnabled end
    winState.infoTagAtStart = options.infotag
    if winState.infoTagAtStart == nil then winState.infoTagAtStart = options.infoTag end
    if winState.infoTagAtStart == nil then winState.infoTagAtStart = options.Intag end
    if winState.infoTagAtStart == nil then winState.infoTagAtStart = false end
    winState.useBlur = options.blur
    if winState.useBlur == nil then winState.useBlur = options.Blur end
    if winState.useBlur == nil then winState.useBlur = false end
    winState.tabBtnVersion = options.tabbtn
    if winState.tabBtnVersion == nil then winState.tabBtnVersion = options.tabBtn end
    if winState.tabBtnVersion == nil then winState.tabBtnVersion = options.TabBtn end
    if winState.tabBtnVersion == nil then winState.tabBtnVersion = options.Tabbtn end
    if type(winState.tabBtnVersion) == "number" then winState.tabBtnVersion = "v" .. tostring(winState.tabBtnVersion) end
    if type(winState.tabBtnVersion) == "string" then winState.tabBtnVersion = winState.tabBtnVersion:lower() else winState.tabBtnVersion = "v1" end
    if winState.tabBtnVersion ~= "v2" then winState.tabBtnVersion = "v1" end
    winState.sidebarWidth = winState.tabBtnVersion == "v2" and 150 or 84
    winState.searchFtr = options.searchftr
    if winState.searchFtr == nil then winState.searchFtr = options.searchFtr end
    if winState.searchFtr == nil then winState.searchFtr = options.SearchFtr end
    if winState.searchFtr == nil then winState.searchFtr = options.SearchFTR end
    winState.searchFtr = winState.searchFtr and true or false
    winState.searchQuery = ""
    winState.searchTabs = {}
    winState.searchGroups = {}
    winState.searchGroupByRow = {}
    winState.searchOriginalVisible = {}
    winState.searchExtraText = {}
    winState.currentOpenDropdown = nil
    winState.createStroke = function(parent, containerStroke)
        local s = Instance.new("UIStroke", parent)
        s.Enabled = not containerStroke or winState.useStrokeUi
        return s
    end

    winState.CanAutoSave = options.CanAutoSave
    if winState.CanAutoSave == nil then winState.CanAutoSave = options.canAutoSave end
    if winState.CanAutoSave == nil then winState.CanAutoSave = false end
    winState.rawFileName = options.fileName or options.FileName or options.file or options.File or ""
    if winState.CanAutoSave then
        if winState.rawFileName == "" then winState.rawFileName = (options.title or "Fireui") .. "_Config" end
        local fullPath = core.getFullPath(winState.rawFileName)
        library._autoSavePath = fullPath
        library._autoSaveEnabled = true
        core.loadConfig(fullPath)
    else
        library._autoSaveEnabled = false
    end

    winState.autoshow = options.autoshow
    if winState.autoshow == nil then winState.autoshow = true end
    winState.addbacksound = options.addbacksound
    if winState.addbacksound == nil then winState.addbacksound = false end
    winState.soundPlayed = false
    winState.playInitSound = function()
        if winState.addbacksound and not winState.soundPlayed then
            winState.soundPlayed = true
            local s = Instance.new("Sound", game.SoundService)
            s.SoundId = "rbxassetid://126047015098640"
            s.Volume = 2
            s:Play()
        end
    end

    local window = {}
    window.Tabs = {}
    window.CurrentTab = nil
    window.ToggleKey = Enum.KeyCode.G
    window.tabbtn = winState.tabBtnVersion
    window.TabBtn = winState.tabBtnVersion
    winState.totalTags = 0
    window._autoSavePath = library._autoSavePath
    window._canAutoSave = winState.CanAutoSave
    function window:SetFileName(newName)
        local fixed = core.getFullPath(newName)
        self._autoSavePath = fixed
        library._autoSavePath = fixed
        if self._canAutoSave or library._autoSaveEnabled then core.loadConfig(fixed) end
        return fixed
    end

    function window:SaveConfig() return core.saveConfig(self._autoSavePath or library._autoSavePath) end
    function window:LoadConfig() return core.loadConfig(self._autoSavePath or library._autoSavePath) end
    function window:SetAutoSave(state)
        self._canAutoSave = state and true or false
        library._autoSaveEnabled = self._canAutoSave
        if state and (self._autoSavePath == "" or not self._autoSavePath) then
            local f = core.getFullPath((options.title or "Fireui").."_Config")
            self._autoSavePath = f
            library._autoSavePath = f
        end
    end

    function window:GetFlags() return library.Flags end
    function window:GetFlag(flag) return library.Flags[flag] end
    function window:SetFlag(flag, val) library.Flags[flag]=val if library._flagApplies[flag] then pcall(library._flagApplies[flag], val) end if
library._autoSaveEnabled then core.saveConfig(library._autoSavePath) end end
    function window:SetTransparency(val)
        val = math.clamp(val or 0, 0, 0.9)
        winState.MainUI.BackgroundTransparency = val
        winState.mainShadowTransparency = 0.35 + (val * 0.3)
        winState.MainShadow.ImageTransparency = winState.mainShadowTransparency
        if winState.applyFade and winState.fadeStates and winState.fadeStates[winState.MainUI] then
            local state = winState.fadeStates[winState.MainUI]
            if state.originals[winState.MainUI] then state.originals[winState.MainUI].BackgroundTransparency = val end
            winState.applyFade(winState.MainUI, state.alpha or 1, false)
        end
    end
    function window:SetToggleKey(key)
        window.ToggleKey = key
    end

    winState.MainShadow = Instance.new("ImageLabel")
    winState.MainShadow.Name = "MainShadow"
    winState.MainShadow.BackgroundTransparency = 1
    winState.MainShadow.Image = "rbxassetid://6015897843"
    winState.MainShadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
    winState.mainShadowTransparency = 0.35
    winState.MainShadow.ImageTransparency = winState.mainShadowTransparency
    winState.MainShadow.ScaleType = Enum.ScaleType.Slice
    winState.MainShadow.SliceCenter = Rect.new(49, 49, 450, 450)
    winState.MainShadow.ZIndex = 0
    winState.MainShadow.Parent = core.ScreenGui
    winState.MainUI = Instance.new("CanvasGroup")
    winState.MainUI.Name = "MainUI"
    winState.MainUI.Size = UDim2.new(0, winState.tabBtnVersion == "v2" and 626 or 560, 0, 360)
    winState.MainUI.AnchorPoint = Vector2.new(0.5, 0.5)
    winState.MainUI.BackgroundColor3 = winState.currentTheme.MainBG
    winState.MainUI.BackgroundTransparency = winState.bgTrans
    winState.MainUI.BorderSizePixel = 0
    winState.MainUI.ZIndex = 1
    winState.MainUI.Parent = core.ScreenGui
    winState.syncShadow = function()
        winState.MainShadow.AnchorPoint = winState.MainUI.AnchorPoint
        winState.MainShadow.Position = winState.MainUI.Position
        winState.MainShadow.Size = UDim2.new(winState.MainUI.Size.X.Scale, winState.MainUI.Size.X.Offset + 60, winState.MainUI.Size.Y.Scale, winState.MainUI.Size.Y.Offset + 60)
        winState.MainShadow.Visible = winState.MainUI.Visible
    end

    winState.syncShadow()
    winState.MainUI:GetPropertyChangedSignal("Position"):Connect(winState.syncShadow)
    winState.MainUI:GetPropertyChangedSignal("Size"):Connect(winState.syncShadow)
    winState.MainUI:GetPropertyChangedSignal("Visible"):Connect(winState.syncShadow)
    winState.MainUI:GetPropertyChangedSignal("AnchorPoint"):Connect(winState.syncShadow)
    winState.UIScale = Instance.new("UIScale")
    winState.UIScale.Scale = 0.80
    winState.UIScale.Parent = winState.MainUI
    winState.ShadowScale = Instance.new("UIScale")
    winState.ShadowScale.Scale = winState.UIScale.Scale
    winState.ShadowScale.Parent = winState.MainShadow
    winState.UIScale:GetPropertyChangedSignal("Scale"):Connect(function()
        winState.ShadowScale.Scale = winState.UIScale.Scale
    end)

    Instance.new("UICorner", winState.MainUI).CornerRadius = UDim.new(0, 12)
    winState.MainStroke = winState.createStroke(winState.MainUI, true)
    winState.MainStroke.Color = winState.currentTheme.Stroke
    winState.MainStroke.Thickness = 2.5
    winState.savedTogglePos = UDim2.new(0.05, 0, 0.1, 30)
    winState.ToggleUI = Instance.new("CanvasGroup")
    winState.ToggleUI.Name = "ToggleUI"
    winState.ToggleUI.Size = UDim2.new(0, 135, 0, 36)
    winState.ToggleUI.BackgroundColor3 = winState.currentTheme.MainBG
    winState.ToggleUI.BackgroundTransparency = winState.bgTrans
    winState.ToggleUI.BorderSizePixel = 0
    winState.ToggleUI.Parent = core.ScreenGui
    Instance.new("UICorner", winState.ToggleUI).CornerRadius = UDim.new(0, 8)
    winState.ToggleStroke = winState.createStroke(winState.ToggleUI)
    winState.ToggleStroke.Color = winState.currentTheme.Stroke
    winState.ToggleStroke.Thickness = 2
    winState.openGuiVersion = "v1"
    winState.openGuiTitle = "Open UI"
    winState.openGuiIcon = "code"
    winState.macBubbleOpen = false
    winState.macBubbleLocked = winState.autoshow and true or false
    winState.macBubbleHidden = false
    winState.macSwipeStart = nil
    winState.macSwipeHandled = false
    winState.MacBubble = Instance.new("CanvasGroup")
    winState.MacBubble.Name = "MacBubble"
    winState.MacBubble.Size = UDim2.new(0, 220, 0, 50)
    winState.MacBubble.AnchorPoint = Vector2.new(0.5, 1)
    winState.MacBubble.Position = UDim2.new(0.5, 0, 1, -14)
    winState.MacBubble.BackgroundColor3 = winState.currentTheme.MainBG
    winState.MacBubble.BackgroundTransparency = winState.bgTrans
    winState.MacBubble.BorderSizePixel = 0
    winState.MacBubble.GroupTransparency = 1
    winState.MacBubble.Visible = false
    winState.MacBubble.ZIndex = 60
    winState.MacBubble.Parent = core.ScreenGui
    Instance.new("UICorner", winState.MacBubble).CornerRadius = UDim.new(0, 12)
    winState.MacBubbleStroke = winState.createStroke(winState.MacBubble)
    winState.MacBubbleStroke.Color = winState.currentTheme.Stroke
    winState.MacBubbleStroke.Thickness = 2
    winState.MacProfile = Instance.new("ImageLabel", winState.MacBubble)
    winState.MacProfile.Name = "MacProfile"
    winState.MacProfile.Size = UDim2.new(0, 34, 0, 34)
    winState.MacProfile.Position = UDim2.new(0, 8, 0.5, -17)
    winState.MacProfile.BackgroundColor3 = winState.currentTheme.SectionBG
    winState.MacProfile.BorderSizePixel = 0
    winState.MacProfile.ZIndex = 61
    if core.LocalPlayer.UserId then
        winState.MacProfile.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(core.LocalPlayer.UserId) .. "&w=100&h=100"
    else
        winState.MacProfile.Image = core.resolveIcon("user", "user")
        winState.MacProfile.ImageColor3 = winState.currentTheme.IconCl
    end

    Instance.new("UICorner", winState.MacProfile).CornerRadius = UDim.new(1, 0)
    winState.MacProfileStroke = winState.createStroke(winState.MacProfile)
    winState.MacProfileStroke.Color = winState.currentTheme.Stroke
    winState.MacProfileStroke.Thickness = 1
    winState.MacProfileLine = Instance.new("Frame", winState.MacBubble)
    winState.MacProfileLine.Name = "MacProfileLine"
    winState.MacProfileLine.Size = UDim2.new(0, 1, 0, 30)
    winState.MacProfileLine.Position = UDim2.new(0, 50, 0.5, -15)
    winState.MacProfileLine.BackgroundColor3 = winState.currentTheme.Stroke
    winState.MacProfileLine.BorderSizePixel = 0
    winState.MacProfileLine.ZIndex = 61
    winState.MacOpenButton = Instance.new("TextButton", winState.MacBubble)
    winState.MacOpenButton.Name = "MacOpenButton"
    winState.MacOpenButton.Size = UDim2.new(1, -66, 0, 34)
    winState.MacOpenButton.Position = UDim2.new(0, 58, 0.5, -17)
    winState.MacOpenButton.BackgroundColor3 = winState.currentTheme.ButtonBG
    winState.MacOpenButton.BackgroundTransparency = winState.bgTrans
    winState.MacOpenButton.BorderSizePixel = 0
    winState.MacOpenButton.Text = winState.openGuiTitle
    winState.MacOpenButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    winState.MacOpenButton.Font = Enum.Font.GothamBold
    winState.MacOpenButton.TextSize = 13
    winState.MacOpenButton.AutoButtonColor = true
    winState.MacOpenButton.ZIndex = 61
    Instance.new("UICorner", winState.MacOpenButton).CornerRadius = UDim.new(0, 8)
    winState.MacOpenStroke = winState.createStroke(winState.MacOpenButton)
    winState.MacOpenStroke.Color = winState.currentTheme.Stroke
    winState.MacOpenStroke.Thickness = 1
    winState.MacBubbleLine = Instance.new("Frame")
    winState.MacBubbleLine.Name = "MacBubbleLine"
    winState.MacBubbleLine.Size = UDim2.new(0, 120, 0, 5)
    winState.MacBubbleLine.AnchorPoint = Vector2.new(0.5, 1)
    winState.MacBubbleLine.Position = UDim2.new(0.5, 0, 1, -8)
    winState.MacBubbleLine.BackgroundColor3 = winState.currentTheme.Stroke
    winState.MacBubbleLine.BorderSizePixel = 0
    winState.MacBubbleLine.Visible = false
    winState.MacBubbleLine.ZIndex = 61
    winState.MacBubbleLine.Parent = core.ScreenGui
    Instance.new("UICorner", winState.MacBubbleLine).CornerRadius = UDim.new(1, 0)
    winState.MacBubbleClick = Instance.new("TextButton")
    winState.MacBubbleClick.Name = "MacBubbleClick"
    winState.MacBubbleClick.Size = UDim2.new(0, 180, 0, 28)
    winState.MacBubbleClick.AnchorPoint = Vector2.new(0.5, 1)
    winState.MacBubbleClick.Position = UDim2.new(0.5, 0, 1, 0)
    winState.MacBubbleClick.BackgroundTransparency = 1
    winState.MacBubbleClick.BorderSizePixel = 0
    winState.MacBubbleClick.Text = ""
    winState.MacBubbleClick.AutoButtonColor = false
    winState.MacBubbleClick.Visible = false
    winState.MacBubbleClick.ZIndex = 62
    winState.MacBubbleClick.Parent = core.ScreenGui
    winState.fadeStates = {}
    winState.applyFade = function(root, alpha, refresh)
        alpha = math.clamp(alpha or 0, 0, 1)
        local state = winState.fadeStates[root]
        if not state then
            state = {originals = {}, alpha = alpha}
            winState.fadeStates[root] = state
        end

        local capture = refresh or (state.alpha and state.alpha >= 0.999 and alpha < 1)
        state.alpha = alpha
        if root:IsA("CanvasGroup") then root.GroupTransparency = 1 - alpha end
        local objects = {root}
        for _, obj in ipairs(root:GetDescendants()) do table.insert(objects, obj) end
        for _, obj in ipairs(objects) do
            local orig = state.originals[obj]
            if not orig or capture then
                orig = {}
                if obj:IsA("GuiObject") then orig.BackgroundTransparency = obj.BackgroundTransparency or 0 end
                if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then orig.TextTransparency = obj.TextTransparency or 0 end
                if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then orig.ImageTransparency = obj.ImageTransparency or 0 end
                if obj:IsA("ScrollingFrame") then orig.ScrollBarImageTransparency = obj.ScrollBarImageTransparency or 0 end
                if obj:IsA("UIStroke") then orig.Transparency = obj.Transparency or 0 end
                state.originals[obj] = orig
            end

            for prop, val in pairs(orig) do
                obj[prop] = val + (1 - val) * (1 - alpha)
            end
        end

        if root == winState.MainUI and winState.MainShadow then
            local shadowOrig = winState.mainShadowTransparency or 0.35
            winState.MainShadow.ImageTransparency = shadowOrig + (1 - shadowOrig) * (1 - alpha)
        end
    end

    winState.tweenFade = function(root, targetAlpha, info)
        targetAlpha = math.clamp(targetAlpha or 0, 0, 1)
        local state = winState.fadeStates[root]
        if not state then
            state = {originals = {}, alpha = 1 - (root.GroupTransparency or 0)}
            winState.fadeStates[root] = state
        end

        if state.tween then state.tween:Cancel() end
        local startAlpha = state.alpha
        if startAlpha == nil then startAlpha = 1 - (root.GroupTransparency or 0) end
        if startAlpha >= 0.999 and targetAlpha < 1 then
            winState.applyFade(root, 1, true)
            startAlpha = 1
        end

        local value = Instance.new("NumberValue")
        value.Value = startAlpha
        local conn = value:GetPropertyChangedSignal("Value"):Connect(function()
            winState.applyFade(root, value.Value, false)
        end)
        local tween = core.TweenService:Create(value, info or TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Value = targetAlpha})
        state.tween = tween
        tween.Completed:Connect(function()
            conn:Disconnect()
            value:Destroy()
            if state.tween == tween then state.tween = nil end
        end)
        tween:Play()
        return tween
    end

    winState.clampTogglePos = function(pos)
        if not pos then return winState.savedTogglePos end
        local viewport = core.ScreenGui.AbsoluteSize
        local camera = workspace and workspace.CurrentCamera
        if camera and camera.ViewportSize and camera.ViewportSize.X > 0 and camera.ViewportSize.Y > 0 then viewport = camera.ViewportSize end
        if not viewport or viewport.X <= 0 or viewport.Y <= 0 then return pos end
        local sizeX = winState.ToggleUI.Size.X.Scale * viewport.X + winState.ToggleUI.Size.X.Offset
        local sizeY = winState.ToggleUI.Size.Y.Scale * viewport.Y + winState.ToggleUI.Size.Y.Offset
        if sizeX <= 0 then sizeX = 135 end
        if sizeY <= 0 then sizeY = 36 end
        local anchor = winState.ToggleUI.AnchorPoint or Vector2.new(0, 0)
        local x = pos.X.Scale * viewport.X + pos.X.Offset
        local y = pos.Y.Scale * viewport.Y + pos.Y.Offset
        local minX = anchor.X * sizeX
        local minY = anchor.Y * sizeY
        local maxX = math.max(minX, viewport.X - (1 - anchor.X) * sizeX)
        local maxY = math.max(minY, viewport.Y - (1 - anchor.Y) * sizeY)
        return UDim2.new(0, math.clamp(x, minX, maxX), 0, math.clamp(y, minY, maxY))
    end

    winState.updateMacBubble = function()
        local showLine = winState.openGuiVersion == "v2" and not winState.macBubbleHidden
        winState.MacBubbleLine.Visible = showLine
        winState.MacBubbleClick.Visible = showLine
        winState.MacBubbleClick.Active = showLine and not winState.macBubbleLocked
        winState.MacBubbleLine.BackgroundTransparency = winState.macBubbleLocked and 0.45 or 0
        if not showLine or winState.macBubbleLocked then
            winState.macBubbleOpen = false
            winState.MacBubble.Visible = false
            winState.applyFade(winState.MacBubble, 0, false)
            winState.MacBubble.Position = UDim2.new(0.5, 0, 1, -14)
            winState.MacBubbleLine.Position = UDim2.new(0.5, 0, 1, -8)
            winState.MacBubbleClick.Position = UDim2.new(0.5, 0, 1, 0)
        end
    end

    winState.setMacBubbleOpen = function(open)
        if winState.openGuiVersion ~= "v2" or winState.macBubbleHidden or winState.macBubbleLocked then
            winState.updateMacBubble()
            return
        end

        winState.macBubbleOpen = open and true or false
        if winState.macBubbleOpen then
            winState.MacBubble.Visible = true
            winState.applyFade(winState.MacBubble, 0, false)
            winState.MacBubble.Position = UDim2.new(0.5, 0, 1, -14)
            core.TweenService:Create(winState.MacBubbleLine, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1, -78)}):Play()
            core.TweenService:Create(winState.MacBubbleClick, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1, -70)}):Play()
            core.TweenService:Create(winState.MacBubble, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1, -22)}):Play()
            winState.tweenFade(winState.MacBubble, 1, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
        else
            core.TweenService:Create(winState.MacBubbleLine, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1, -8)}):Play()
            core.TweenService:Create(winState.MacBubbleClick, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1, 0)}):Play()
            core.TweenService:Create(winState.MacBubble, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1, -14)}):Play()
            local t = winState.tweenFade(winState.MacBubble, 0, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
            t.Completed:Connect(function()
                if not winState.macBubbleOpen then winState.MacBubble.Visible = false end
            end)
        end
    end

    winState.toggleMacBubble = function()
        if winState.openGuiVersion ~= "v2" or winState.macBubbleHidden or winState.macBubbleLocked then
            winState.updateMacBubble()
            return
        end

        winState.setMacBubbleOpen(not winState.macBubbleOpen)
    end

    winState.MacBubbleClick.MouseButton1Click:Connect(function()
        if winState.macSwipeHandled then
            winState.macSwipeHandled = false
            return
        end

        winState.toggleMacBubble()
    end)
    winState.MacBubbleClick.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            winState.macSwipeStart = input.Position
            winState.macSwipeHandled = false
        end
    end)
    winState.MacBubbleClick.InputEnded:Connect(function(input)
        if not winState.macSwipeStart then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local deltaY = winState.macSwipeStart.Y - input.Position.Y
        winState.macSwipeStart = nil
        if deltaY > 24 then
            winState.macSwipeHandled = true
            winState.setMacBubbleOpen(true)
        elseif deltaY < -24 then
            winState.macSwipeHandled = true
            winState.setMacBubbleOpen(false)
        end
    end)
    winState.MacOpenButton.MouseButton1Click:Connect(function()
        if winState.macBubbleLocked then return end
        winState.showMainUI()
    end)
    winState.loadingScreenUsed = false
    winState.loadingBlurActive = false
    winState.blurEffect = nil
    winState.ensureBlurEffect = function()
        if not winState.blurEffect then
            winState.blurEffect = core.Lighting:FindFirstChild("FireuiBlur")
            if not winState.blurEffect then
                winState.blurEffect = Instance.new("BlurEffect")
                winState.blurEffect.Name = "FireuiBlur"
                winState.blurEffect.Size = 0
                winState.blurEffect.Parent = core.Lighting
            end
        end

        return winState.blurEffect
    end

    if winState.useBlur then
        winState.ensureBlurEffect()
    end

    winState.updateBlur = function()
        if winState.loadingBlurActive then
            local e = winState.ensureBlurEffect()
            e.Size = 24
            return
        end

        if not winState.useBlur then
            if winState.blurEffect then
                winState.blurEffect.Size = 0
            end

            return
        end

        if not winState.blurEffect then
            return
        end

        if not winState.MainUI.Visible then
            winState.blurEffect.Size = 0
            return
        end

        local alpha = 1 - math.clamp(winState.MainUI.GroupTransparency, 0, 1)
        winState.blurEffect.Size = alpha * 24
    end

    winState.blurConn = core.RunService.RenderStepped:Connect(function()
        winState.updateBlur()
    end)

    winState.showMainUI = function()
        winState.macBubbleLocked = true
        winState.macBubbleHidden = false
        winState.MainUI.Visible = true
        if winState.openGuiVersion == "v2" then
            winState.ToggleUI.Visible = false
        else
            winState.ToggleUI.Visible = true
        end

        winState.updateMacBubble()
        core.TweenService:Create(winState.MainUI, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0.6, 0)}):Play()
        winState.tweenFade(winState.MainUI, 1, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
        if winState.openGuiVersion ~= "v2" then
            core.TweenService:Create(winState.ToggleUI, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(-0.5, 0,
winState.savedTogglePos.Y.Scale, winState.savedTogglePos.Y.Offset)}):Play()
            local t = winState.tweenFade(winState.ToggleUI, 0, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
            t.Completed:Connect(function()
                if winState.MainUI.GroupTransparency == 0 then
                    winState.ToggleUI.Visible = false
                end
            end)
        end

        winState.playInitSound()
    end

    winState.hideMainUI = function()
        winState.macBubbleLocked = false
        winState.macBubbleHidden = false
        winState.MainUI.Visible = true
        if winState.openGuiVersion == "v2" then
            winState.ToggleUI.Visible = false
            winState.updateMacBubble()
        else
            winState.savedTogglePos = winState.clampTogglePos(winState.savedTogglePos)
            winState.ToggleUI.Visible = true
            winState.ToggleUI.Position = UDim2.new(-0.5, 0, winState.savedTogglePos.Y.Scale, winState.savedTogglePos.Y.Offset)
            winState.applyFade(winState.ToggleUI, 0, false)
            core.TweenService:Create(winState.ToggleUI, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = winState.savedTogglePos}):Play()
            winState.tweenFade(winState.ToggleUI, 1, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
            winState.updateMacBubble()
        end

        core.TweenService:Create(winState.MainUI, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1.5, 0)}):Play()
        local t = winState.tweenFade(winState.MainUI, 0, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
        t.Completed:Connect(function()
            if winState.openGuiVersion == "v2" or winState.ToggleUI.GroupTransparency == 0 then
                winState.MainUI.Visible = false
            end
        end)
    end

    if winState.autoshow then
        winState.macBubbleLocked = true
        winState.macBubbleHidden = false
        winState.MainUI.Visible = true
        winState.MainUI.Position = UDim2.new(0.5, 0, 1.5, 0)
        winState.applyFade(winState.MainUI, 0, false)
        winState.ToggleUI.Visible = false
        winState.ToggleUI.Position = UDim2.new(-0.5, 0, winState.savedTogglePos.Y.Scale, winState.savedTogglePos.Y.Offset)
        winState.applyFade(winState.ToggleUI, 0, false)
    else
        winState.macBubbleLocked = false
        winState.macBubbleHidden = false
        winState.MainUI.Visible = false
        winState.MainUI.Position = UDim2.new(0.5, 0, 1.5, 0)
        winState.applyFade(winState.MainUI, 0, false)
        winState.savedTogglePos = winState.clampTogglePos(winState.savedTogglePos)
        winState.ToggleUI.Visible = true
        winState.ToggleUI.Position = winState.savedTogglePos
        winState.applyFade(winState.ToggleUI, 1, false)
    end

    winState.updateMacBubble()

    winState.Header = Instance.new("Frame", winState.MainUI)
    winState.Header.Name = "Header"
    winState.Header.Size = UDim2.new(1, 0, 0, 52)
    winState.Header.BackgroundColor3 = winState.currentTheme.HeaderBG
    winState.Header.BackgroundTransparency = winState.bgTrans
    winState.Header.BorderSizePixel = 0
    winState.Header.ClipsDescendants = true
    Instance.new("UICorner", winState.Header).CornerRadius = UDim.new(0, 12)
    winState.Fix = Instance.new("Frame", winState.Header)
    winState.Fix.Size = UDim2.new(1, 0, 0, 12)
    winState.Fix.Position = UDim2.new(0, 0, 1, -12)
    winState.Fix.BackgroundColor3 = winState.currentTheme.HeaderBG
    winState.Fix.BackgroundTransparency = winState.bgTrans
    winState.Fix.BorderSizePixel = 0
    winState.headerIcon = Instance.new("ImageLabel", winState.Header)
    winState.headerIcon.Name = "HeaderIcon"
    winState.headerIcon.Size = UDim2.new(0, 30, 0, 30)
    winState.headerIcon.Position = UDim2.new(0, 10, 0.5, -15)
    winState.headerIcon.BackgroundColor3 = winState.currentTheme.SectionBG
    winState.headerIcon.BackgroundTransparency = winState.bgTrans
    winState.headerIcon.Image = winState.windowIcon
    winState.headerIcon.ImageColor3 = winState.currentTheme.IconCl
    winState.headerIcon.BorderSizePixel = 0
    Instance.new("UICorner", winState.headerIcon).CornerRadius = UDim.new(0, 8)
    winState.headerTitle = Instance.new("TextLabel", winState.Header)
    winState.headerTitle.Name = "HeaderTitle"
    winState.headerTitle.Size = UDim2.new(0, 106, 0, 18)
    winState.headerTitle.Position = UDim2.new(0, 48, 0, 8)
    winState.headerTitle.BackgroundTransparency = 1
    winState.headerTitle.Text = winState.windowTitle
    winState.headerTitle.TextColor3 = Color3.new(1, 1, 1)
    winState.headerTitle.Font = Enum.Font.GothamBold
    winState.headerTitle.TextSize = 13
    winState.headerTitle.TextXAlignment = Enum.TextXAlignment.Left
    winState.headerTitle.ClipsDescendants = false
    winState.headerTitle.TextScaled = true
    winState.headerTitleConstraint = Instance.new("UITextSizeConstraint", winState.headerTitle)
    winState.headerTitleConstraint.MaxTextSize = 13
    winState.infoTagVisible = false
    winState.infoTagX = UDim.new(0.5, 0)
    winState.infoTagDragging = false
    winState.infoTagDragInput = nil
    winState.infoTagDragStart = nil
    winState.infoTagStartPos = nil
    winState.infoTagTween = nil
    winState.infoTag = Instance.new("CanvasGroup", core.ScreenGui)
    winState.infoTag.Name = "InfoTag"
    winState.infoTag.Size = UDim2.new(0, 0, 0, 28)
    winState.infoTag.AutomaticSize = Enum.AutomaticSize.X
    winState.infoTag.AnchorPoint = Vector2.new(0.5, 0)
    winState.infoTag.Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, -50)
    winState.infoTag.BackgroundColor3 = winState.currentTheme.SectionBG
    winState.infoTag.BackgroundTransparency = winState.bgTrans
    winState.infoTag.BorderSizePixel = 0
    winState.infoTag.Active = true
    winState.infoTag.Visible = false
    winState.infoTag.ZIndex = 100
    Instance.new("UICorner", winState.infoTag).CornerRadius = UDim.new(1, 0)
    winState.infoTagStroke = winState.createStroke(winState.infoTag)
    winState.infoTagStroke.Color = winState.currentTheme.Stroke
    winState.infoTagStroke.Thickness = 1
    winState.infoTagPad = Instance.new("UIPadding", winState.infoTag)
    winState.infoTagPad.PaddingLeft = UDim.new(0, 14)
    winState.infoTagPad.PaddingRight = UDim.new(0, 32)
    winState.infoTagCloseBtn = Instance.new("TextButton", winState.infoTag)
    winState.infoTagCloseBtn.Name = "InfoTagCloseButton"
    winState.infoTagCloseBtn.Size = UDim2.new(0, 20, 0, 20)
    winState.infoTagCloseBtn.Position = UDim2.new(1, 6, 0.5, -10)
    winState.infoTagCloseBtn.BackgroundColor3 = winState.currentTheme.ButtonBG
    winState.infoTagCloseBtn.BackgroundTransparency = winState.bgTrans
    winState.infoTagCloseBtn.BorderSizePixel = 0
    winState.infoTagCloseBtn.AutoButtonColor = false
    winState.infoTagCloseBtn.Text = "-"
    winState.infoTagCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    winState.infoTagCloseBtn.Font = Enum.Font.GothamBold
    winState.infoTagCloseBtn.TextSize = 16
    winState.infoTagCloseBtn.ZIndex = 103
    Instance.new("UICorner", winState.infoTagCloseBtn).CornerRadius = UDim.new(1, 0)
    winState.infoTagCloseStroke = winState.createStroke(winState.infoTagCloseBtn)
    winState.infoTagCloseStroke.Color = winState.currentTheme.Stroke
    winState.infoTagCloseStroke.Thickness = 1
    winState.infoTagCloseBtn.MouseButton1Click:Connect(function()
        winState.disableInfoTag()
    end)
    winState.infoTagCloseBtn.MouseEnter:Connect(function()
        core.TweenService:Create(winState.infoTagCloseBtn, TweenInfo.new(0.15), {BackgroundColor3 = winState.currentTheme.Accent}):Play()
    end)
    winState.infoTagCloseBtn.MouseLeave:Connect(function()
        core.TweenService:Create(winState.infoTagCloseBtn, TweenInfo.new(0.15), {BackgroundColor3 = winState.currentTheme.ButtonBG}):Play()
    end)
    winState.infoTagLabel = Instance.new("TextLabel", winState.infoTag)
    winState.infoTagLabel.Name = "InfoTagLabel"
    winState.infoTagLabel.Size = UDim2.new(0, 0, 1, 0)
    winState.infoTagLabel.Position = UDim2.new(0, 0, 0, 0)
    winState.infoTagLabel.AutomaticSize = Enum.AutomaticSize.X
    winState.infoTagLabel.BackgroundTransparency = 1
    winState.infoTagLabel.Active = true
    winState.infoTagLabel.Text = "FPS: 0 | Player: " .. core.LocalPlayer.DisplayName .. " | Time: " .. os.date("%H:%M:%S")
    winState.infoTagLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    winState.infoTagLabel.Font = Enum.Font.GothamMedium
    winState.infoTagLabel.TextSize = 12
    winState.infoTagLabel.TextXAlignment = Enum.TextXAlignment.Center
    winState.infoTagLabel.ZIndex = 102
    winState.getInfoTagViewportX = function()
        local viewport = core.ScreenGui.AbsoluteSize
        local camera = workspace and workspace.CurrentCamera
        if camera and camera.ViewportSize and camera.ViewportSize.X > 0 then
            viewport = camera.ViewportSize
        end
        if viewport and viewport.X > 0 then
            return viewport.X
        end
        return 0
    end
    winState.clampInfoTagCenter = function(center, viewportX)
        if not viewportX or viewportX <= 0 then
            return center
        end
        local width = winState.infoTag.AbsoluteSize.X or 0
        if width <= 0 then
            width = (winState.infoTagLabel.AbsoluteSize.X or 0) + 46
        end
        if width >= viewportX then
            return viewportX / 2
        end
        return math.clamp(center, width / 2, viewportX - width / 2)
    end
    local function beginInfoTagDrag(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if winState.infoTagTween then
                winState.infoTagTween:Cancel()
            end
            winState.infoTagDragging = true
            winState.infoTagDragInput = input
            winState.infoTagDragStart = input.Position
            winState.infoTagStartPos = winState.infoTag.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    winState.infoTagDragging = false
                end
            end)
        end
    end
    local function changedInfoTagDrag(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            winState.infoTagDragInput = input
        end
    end
    winState.infoTag.InputBegan:Connect(beginInfoTagDrag)
    winState.infoTagLabel.InputBegan:Connect(beginInfoTagDrag)
    winState.infoTag.InputChanged:Connect(changedInfoTagDrag)
    winState.infoTagLabel.InputChanged:Connect(changedInfoTagDrag)
    core.UIS.InputChanged:Connect(function(input)
        if input == winState.infoTagDragInput and winState.infoTagDragging then
            local viewportX = winState.getInfoTagViewportX()
            local startCenter = winState.infoTagStartPos.X.Scale * viewportX + winState.infoTagStartPos.X.Offset
            local center = winState.clampInfoTagCenter(startCenter + (input.Position.X - winState.infoTagDragStart.X), viewportX)
            winState.infoTagX = UDim.new(0, center)
            winState.infoTag.Position = UDim2.new(0, center, winState.infoTagStartPos.Y.Scale, winState.infoTagStartPos.Y.Offset)
        end
    end)
    core.UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            winState.infoTagDragging = false
        end
    end)
    winState.fpsCount = 0
    winState.fpsValue = 0
    winState.lastFpsUpdate = tick()
    core.RunService.RenderStepped:Connect(function()
        winState.fpsCount = winState.fpsCount + 1
        local now = tick()
        local elapsed = now - winState.lastFpsUpdate
        if elapsed >= 0.5 then
            winState.fpsValue = math.floor(winState.fpsCount / elapsed + 0.5)
            winState.fpsCount = 0
            winState.lastFpsUpdate = now
            winState.infoTagLabel.Text = "FPS: " .. tostring(winState.fpsValue) .. " | Player: " .. core.LocalPlayer.DisplayName .. " | Time: " .. os.date("%H:%M:%S")
        end
    end)

    winState.enableInfoTag = function()
        if winState.infoTagVisible then
            return
        end

        winState.infoTagVisible = true
        winState.infoTag.Visible = true
        winState.infoTag.Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, -50)
        winState.infoTagTween = core.TweenService:Create(winState.infoTag, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, 12)})
        winState.infoTagTween:Play()
    end

    winState.disableInfoTag = function()
        if not winState.infoTagVisible then
            return
        end

        winState.infoTagVisible = false
        winState.infoTagDragging = false
        winState.infoTagTween = core.TweenService:Create(winState.infoTag, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, -50)})
        winState.infoTagTween:Play()
        task.delay(0.31, function()
            if not winState.infoTagVisible then winState.infoTag.Visible = false end
        end)
    end

    winState.toggleIntag = function()
        if winState.infoTagVisible then
            winState.disableInfoTag()
        else
            winState.enableInfoTag()
        end
    end

    function window:EnableInfoTag()
        winState.enableInfoTag()
    end

    function window:DisableInfoTag()
        winState.disableInfoTag()
    end

    task.spawn(function()
        task.wait(0.08)
        if winState.loadingScreenUsed then return end
        if winState.autoshow then
            winState.showMainUI()
        end

        if winState.infoTagAtStart then
            winState.enableInfoTag()
        end
    end)

    winState.headerTitleBtn = Instance.new("TextButton", winState.Header)
    winState.headerTitleBtn.Name = "HeaderTitleButton"
    winState.headerTitleBtn.Size = UDim2.new(0, 106, 0, 32)
    winState.headerTitleBtn.Position = UDim2.new(0, 48, 0, 8)
    winState.headerTitleBtn.BackgroundTransparency = 1
    winState.headerTitleBtn.Text = ""
    winState.headerTitleBtn.ZIndex = 10
    winState.headerTitleBtn.MouseButton1Click:Connect(winState.toggleIntag)
    winState.headerDesc = Instance.new("TextLabel", winState.Header)
    winState.headerDesc.Name = "HeaderDesc"
    winState.headerDesc.Size = UDim2.new(0, 106, 0, 14)
    winState.headerDesc.Position = UDim2.new(0, 48, 0, 27)
    winState.headerDesc.BackgroundTransparency = 1
    winState.headerDesc.Text = winState.windowDesc
    winState.headerDesc.TextColor3 = Color3.fromRGB(150, 150, 150)
    winState.headerDesc.Font = Enum.Font.Gotham
    winState.headerDesc.TextSize = 11
    winState.headerDesc.TextXAlignment = Enum.TextXAlignment.Left
    winState.headerDesc.ClipsDescendants = false
    winState.headerDesc.TextScaled = true
    winState.headerDescConstraint = Instance.new("UITextSizeConstraint", winState.headerDesc)
    winState.headerDescConstraint.MaxTextSize = 11
    if winState.tabBtnVersion ~= "v2" then
        winState.tabLabel = Instance.new("TextLabel", winState.Header)
        winState.tabLabel.Name = "ActiveTabLabel"
        winState.tabLabel.Size = UDim2.new(0, 100, 0, 32)
        winState.tabLabel.Position = UDim2.new(0, 170, 0.5, -16)
        winState.tabLabel.BackgroundTransparency = 1
        winState.tabLabel.Text = ""
        winState.tabLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        winState.tabLabel.Font = Enum.Font.GothamBold
        winState.tabLabel.TextSize = 15
        winState.tabLabel.TextXAlignment = Enum.TextXAlignment.Left
        winState.tabLabel.ClipsDescendants = false
        winState.tabLabel.TextScaled = true
        winState.tabLabelConstraint = Instance.new("UITextSizeConstraint", winState.tabLabel)
        winState.tabLabelConstraint.MaxTextSize = 15
    end

    winState.VLine = Instance.new("Frame", winState.Header)
    winState.VLine.Name = "ProfileLine"
    winState.VLine.Size = UDim2.new(0, 1, 0, 32)
    winState.VLine.Position = UDim2.new(0, 160, 0.5, -16)
    winState.VLine.BackgroundColor3 = winState.currentTheme.Stroke
    winState.VLine.BorderSizePixel = 0
    winState.VLine.ZIndex = 5
    winState.VLine.Visible = winState.useStrokeUi
    winState.headerStroke = Instance.new("Frame", winState.Header)
    winState.headerStroke.Name = "HeaderStroke"
    winState.headerStroke.Size = UDim2.new(1, 0, 0, 1)
    winState.headerStroke.Position = UDim2.new(0, 0, 1, -1)
    winState.headerStroke.BackgroundColor3 = winState.currentTheme.Stroke
    winState.headerStroke.BorderSizePixel = 0
    winState.headerStroke.ZIndex = 5
    winState.headerStroke.Visible = winState.useStrokeUi
    winState.TagContainer = Instance.new("ScrollingFrame", winState.Header)
    winState.TagContainer.Name = "TagContainer"
    winState.TagContainer.Size = UDim2.new(0, 155, 0, 24)
    winState.TagContainer.Position = UDim2.new(0, winState.tabBtnVersion == "v2" and 170 or 275, 0.5, -12)
    winState.TagContainer.BackgroundTransparency = 1
    winState.TagContainer.BorderSizePixel = 0
    winState.TagContainer.ScrollBarThickness = 0
    winState.TagContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
    winState.TagContainer.AutomaticCanvasSize = Enum.AutomaticSize.X
    winState.TagContainer.ScrollingDirection = Enum.ScrollingDirection.X
    winState.TagContainer.ClipsDescendants = true
    winState.tagLayout = Instance.new("UIListLayout", winState.TagContainer)
    winState.tagLayout.FillDirection = Enum.FillDirection.Horizontal
    winState.tagLayout.SortOrder = Enum.SortOrder.LayoutOrder
    winState.tagLayout.Padding = UDim.new(0, 6)
    winState.tagLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    winState.LeftTabBar = Instance.new("Frame", winState.MainUI)
    winState.LeftTabBar.Name = "LeftTabBar"
    winState.LeftTabBar.Size = UDim2.new(0, 1, 1, -52)
    winState.LeftTabBar.Position = UDim2.new(0, winState.sidebarWidth, 0, 52)
    winState.LeftTabBar.BackgroundColor3 = winState.currentTheme.Stroke
    winState.LeftTabBar.BorderSizePixel = 0
    winState.LeftTabBar.ZIndex = 5
    winState.LeftTabBar.Visible = winState.useStrokeUi
    winState.Sidebar = Instance.new("Frame", winState.MainUI)
    winState.Sidebar.Name = "Sidebar"
    winState.Sidebar.Size = UDim2.new(0, winState.sidebarWidth, 1, -52)
    winState.Sidebar.Position = UDim2.new(0, 0, 0, 52)
    winState.Sidebar.BackgroundTransparency = 1
    winState.SidebarScroll = Instance.new("ScrollingFrame", winState.Sidebar)
    winState.SidebarScroll.Name = "SidebarScroll"
    winState.SidebarScroll.Size = UDim2.new(1, 0, 1, 0)
    winState.SidebarScroll.Position = UDim2.new(0, 0, 0, 0)
    winState.SidebarScroll.BackgroundTransparency = 1
    winState.SidebarScroll.BorderSizePixel = 0
    winState.SidebarScroll.ScrollBarThickness = 0
    winState.SidebarScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    winState.SidebarScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    winState.sidebarLayout = Instance.new("UIListLayout", winState.SidebarScroll)
    winState.sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
    winState.sidebarLayout.Padding = UDim.new(0, 6)
    winState.sidebarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    winState.sidebarTopPad = Instance.new("UIPadding", winState.SidebarScroll)
    winState.sidebarTopPad.PaddingTop = UDim.new(0, 6)
    winState.SearchBox = Instance.new("Frame", winState.Sidebar)
    winState.SearchBox.Name = "SearchBox"
    winState.SearchBox.Size = UDim2.new(1, -12, 0, 32)
    winState.SearchBox.Position = UDim2.new(0, 6, 0, 6)
    winState.SearchBox.BackgroundColor3 = winState.currentTheme.ButtonBG
    winState.SearchBox.BackgroundTransparency = winState.bgTrans
    winState.SearchBox.BorderSizePixel = 0
    winState.SearchBox.Visible = winState.searchFtr
    winState.SearchBox.ZIndex = 6
    Instance.new("UICorner", winState.SearchBox).CornerRadius = UDim.new(0, 6)
    winState.SearchStroke = winState.createStroke(winState.SearchBox)
    winState.SearchStroke.Color = winState.currentTheme.Stroke
    winState.SearchStroke.Thickness = 1
    winState.SearchIcon = Instance.new("ImageLabel", winState.SearchBox)
    winState.SearchIcon.Name = "SearchIcon"
    winState.SearchIcon.Size = UDim2.new(0, 16, 0, 16)
    winState.SearchIcon.Position = UDim2.new(0, 8, 0.5, -8)
    winState.SearchIcon.BackgroundTransparency = 1
    winState.SearchIcon.BorderSizePixel = 0
    winState.SearchIcon.Image = core.resolveIcon("search", "search")
    winState.SearchIcon.ImageColor3 = winState.currentTheme.IconCl
    winState.SearchIcon.ZIndex = 7
    winState.SearchInput = Instance.new("TextBox", winState.SearchBox)
    winState.SearchInput.Name = "SearchInput"
    winState.SearchInput.Size = UDim2.new(1, -34, 1, 0)
    winState.SearchInput.Position = UDim2.new(0, 30, 0, 0)
    winState.SearchInput.BackgroundTransparency = 1
    winState.SearchInput.BorderSizePixel = 0
    winState.SearchInput.Text = ""
    winState.SearchInput.PlaceholderText = "Search..."
    winState.SearchInput.TextColor3 = Color3.fromRGB(255, 255, 255)
    winState.SearchInput.PlaceholderColor3 = Color3.fromRGB(150, 150, 150)
    winState.SearchInput.Font = Enum.Font.GothamMedium
    winState.SearchInput.TextSize = 12
    winState.SearchInput.TextXAlignment = Enum.TextXAlignment.Left
    winState.SearchInput.ClearTextOnFocus = false
    winState.SearchInput.ZIndex = 7
    winState.updateSearchLayout = function()
        winState.SearchBox.Visible = winState.searchFtr
        if winState.searchFtr then
            winState.SidebarScroll.Position = UDim2.new(0, 0, 0, 44)
            winState.SidebarScroll.Size = UDim2.new(1, 0, 1, -44)
        else
            winState.SidebarScroll.Position = UDim2.new(0, 0, 0, 0)
            winState.SidebarScroll.Size = UDim2.new(1, 0, 1, 0)
        end
    end

    local genericSearchNames = {Frame = true, TextLabel = true, TextButton = true, TextBox = true, ImageLabel = true, ImageButton = true, ScrollingFrame = true, CanvasGroup = true}
    local function normalizeSearchText(text)
        text = tostring(text or ""):lower()
        text = text:gsub("<[^>]+>", " ")
        text = text:gsub("[%s%p]+", " ")
        return text
    end

    local function collectSearchText(obj)
        local parts = {}
        local totalLength = 0
        local function addPart(text)
            if text and text ~= "" and totalLength < 900 then
                table.insert(parts, tostring(text))
                totalLength = totalLength + #tostring(text) + 1
            end
        end

        if obj.Name and not genericSearchNames[obj.Name] then addPart(obj.Name) end
        if winState.searchExtraText[obj] then addPart(winState.searchExtraText[obj]) end
        local objects = {obj}
        for _, descendant in ipairs(obj:GetDescendants()) do table.insert(objects, descendant) end
        for _, descendant in ipairs(objects) do
            if descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox") then
                addPart(descendant.Text)
                if descendant:IsA("TextBox") then addPart(descendant.PlaceholderText) end
            end
        end

        return normalizeSearchText(table.concat(parts, " "))
    end

    local function searchMatches(text, tokens)
        for _, token in ipairs(tokens) do
            if not text:find(token, 1, true) then return false end
        end

        return true
    end

    local function setSearchVisible(obj, visible)
        if winState.searchOriginalVisible[obj] == nil then winState.searchOriginalVisible[obj] = obj.Visible end
        obj.Visible = visible
    end

    winState.restoreSearch = function()
        for obj, visible in pairs(winState.searchOriginalVisible) do
            if obj.Parent then obj.Visible = visible end
        end

        winState.searchOriginalVisible = {}
        for _, group in ipairs(winState.searchGroups) do
            group.SearchLeftVisible = nil
            group.SearchRightVisible = nil
            if group.UpdateLine then group.UpdateLine() end
        end
    end

    local filterContainer
    local function filterSection(box, tokens, force, context)
        local header = box:FindFirstChild("Header")
        local content = box:FindFirstChild("Content")
        local titleText = header and collectSearchText(header) or normalizeSearchText(box.Name:gsub("Section$", ""))
        local sectionContext = context .. " " .. titleText
        local titleMatch = force or searchMatches(sectionContext, tokens)
        local contentMatch = false
        if content then contentMatch = filterContainer(content, tokens, titleMatch, sectionContext) end
        local match = titleMatch or contentMatch
        setSearchVisible(box, match)
        if content then setSearchVisible(content, match) end
        return match
    end

    local function filterGroup(row, tokens, force, context)
        local leftScroll = row:FindFirstChild("GroupLeft")
        local rightScroll = row:FindFirstChild("GroupRight")
        local leftContent = leftScroll and leftScroll:FindFirstChild("GroupLeftContent") or nil
        local rightContent = rightScroll and rightScroll:FindFirstChild("GroupRightContent") or nil
        local leftMatch = leftContent and filterContainer(leftContent, tokens, force, context) or false
        local rightMatch = rightContent and filterContainer(rightContent, tokens, force, context) or false
        local match = force or leftMatch or rightMatch
        setSearchVisible(row, match)
        if leftScroll then setSearchVisible(leftScroll, force or leftMatch) end
        if rightScroll then setSearchVisible(rightScroll, force or rightMatch) end
        local groupData = winState.searchGroupByRow[row]
        if groupData then
            groupData.SearchLeftVisible = force or leftMatch
            groupData.SearchRightVisible = force or rightMatch
        end

        return match
    end

    local function filterTabbox(box, tokens, force, context)
        local bar = box:FindFirstChild("SubTabBar")
        local pages = box:FindFirstChild("SubTabPages")
        local any = false
        local entries = {}
        local chosen = nil
        if pages then
            for _, page in ipairs(pages:GetChildren()) do
                if page:IsA("GuiObject") then
                    local subName = page.Name:gsub("Page$", "")
                    local button = bar and bar:FindFirstChild(subName .. "Btn") or nil
                    local subContext = context .. " " .. normalizeSearchText(subName)
                    local nameMatch = force or searchMatches(subContext, tokens)
                    local contentMatch = filterContainer(page, tokens, nameMatch, subContext)
                    local match = nameMatch or contentMatch
                    local wasVisible = winState.searchOriginalVisible[page]
                    if wasVisible == nil then wasVisible = page.Visible end
                    local entry = {Page = page, Button = button, Match = match, WasVisible = wasVisible}
                    table.insert(entries, entry)
                    if match then
                        any = true
                        if not chosen or (wasVisible and not chosen.WasVisible) then chosen = entry end
                    end
                end
            end
        end

        for _, entry in ipairs(entries) do
            setSearchVisible(entry.Page, entry == chosen)
            if entry.Button then setSearchVisible(entry.Button, entry.Match) end
        end

        setSearchVisible(box, force or any)
        return force or any
    end

    filterContainer = function(container, tokens, force, context)
        local any = false
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("GuiObject") then
                local match = false
                if child.Name == "GroupRow" then
                    match = filterGroup(child, tokens, force, context)
                elseif child.Name == "Tabbox" then
                    match = filterTabbox(child, tokens, force, context)
                elseif child.Name:match("Section$") then
                    match = filterSection(child, tokens, force, context)
                else
                    local text = context .. " " .. collectSearchText(child)
                    match = force or searchMatches(text, tokens)
                    setSearchVisible(child, match)
                end

                if match then any = true end
            end
        end

        return any
    end

    winState.applySearch = function()
        local raw = winState.SearchInput and winState.SearchInput.Text or ""
        local normalized = normalizeSearchText(raw):gsub("^%s+", ""):gsub("%s+$", "")
        winState.searchQuery = normalized
        if not winState.searchFtr or normalized == "" then
            winState.restoreSearch()
            return
        end

        local tokens = {}
        for token in normalized:gmatch("%S+") do table.insert(tokens, token) end
        local firstMatch = nil
        local currentMatch = false
        local tabButtons = {}
        for _, tab in ipairs(winState.searchTabs) do
            tabButtons[tab.Button] = true
            local nameText = normalizeSearchText(tab.Name)
            local nameMatch = searchMatches(nameText, tokens)
            local contentMatch = filterContainer(tab.Scroll, tokens, nameMatch, nameText)
            tab.SearchMatch = nameMatch or contentMatch
            setSearchVisible(tab.Button, tab.SearchMatch)
            if tab.SearchMatch and not firstMatch then firstMatch = tab end
            if window.CurrentTab and window.CurrentTab.Index == tab.Index and tab.SearchMatch then currentMatch = true end
        end

        for _, child in ipairs(winState.SidebarScroll:GetChildren()) do
            if child:IsA("GuiObject") and not tabButtons[child] then
                setSearchVisible(child, searchMatches(collectSearchText(child), tokens))
            end
        end

        if not currentMatch and firstMatch and winState.selectTab then winState.selectTab(firstMatch) end
        for _, group in ipairs(winState.searchGroups) do
            if group.UpdateLine then group.UpdateLine() end
        end
    end

    winState.setSearchFtr = function(state)
        winState.searchFtr = state and true or false
        winState.updateSearchLayout()
        if not winState.searchFtr and winState.SearchInput.Text ~= "" then
            winState.SearchInput.Text = ""
        else
            winState.applySearch()
        end

        return winState.searchFtr
    end

    function window:searchftr(state)
        if state == nil then state = true end
        return winState.setSearchFtr(state)
    end

    function window:SetSearchFtr(state)
        return window:searchftr(state)
    end

    winState.SearchInput:GetPropertyChangedSignal("Text"):Connect(winState.applySearch)
    winState.updateSearchLayout()
    winState.makeFadeLine = function(parent, sizeX)
        local line = Instance.new("Frame", parent)
        line.Size = UDim2.new(0, sizeX, 0, 3)
        line.BackgroundColor3 = winState.currentTheme.Stroke
        line.BorderSizePixel = 0
        line.Visible = true
        local corner = Instance.new("UICorner", line)
        corner.CornerRadius = UDim.new(1, 0)
        local gradient = Instance.new("UIGradient", line)
        gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.55),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 0.55)
        })

        return line
    end

    function window:AddDivider(title)
        local holder = Instance.new("Frame", winState.SidebarScroll)
        holder.BackgroundTransparency = 1
        holder.Size = UDim2.new(1, -12, 0, 14)
        if not title then
            local line = winState.makeFadeLine(holder, 0)
            line.Size = UDim2.new(1, 0, 0, 3)
            line.Position = UDim2.new(0, 0, 0.5, -1)
            return
        end

        local layout = Instance.new("UIListLayout", holder)
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.Padding = UDim.new(0, 4)
        local leftLine = Instance.new("Frame", holder)
        leftLine.Size = UDim2.new(0, 0, 0, 3)
        leftLine.BackgroundColor3 = winState.currentTheme.Stroke
        leftLine.BorderSizePixel = 0
        leftLine.LayoutOrder = 1
        leftLine.Visible = true
        Instance.new("UICorner", leftLine).CornerRadius = UDim.new(1, 0)
        local leftFlex = Instance.new("UIFlexItem", leftLine)
        leftFlex.FlexMode = Enum.UIFlexMode.Fill
        local leftGradient = Instance.new("UIGradient", leftLine)
        leftGradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.55),
            NumberSequenceKeypoint.new(1, 0)
        })

        local label = Instance.new("TextLabel", holder)
        label.Size = UDim2.new(0, 0, 0, 12)
        label.AutomaticSize = Enum.AutomaticSize.X
        label.BackgroundTransparency = 1
        label.Text = title
        label.TextColor3 = Color3.fromRGB(150, 150, 150)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 8
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.LayoutOrder = 2
        local rightLine = Instance.new("Frame", holder)
        rightLine.Size = UDim2.new(0, 0, 0, 3)
        rightLine.BackgroundColor3 = winState.currentTheme.Stroke
        rightLine.BorderSizePixel = 0
        rightLine.LayoutOrder = 3
        rightLine.Visible = true
        Instance.new("UICorner", rightLine).CornerRadius = UDim.new(1, 0)
        local rightFlex = Instance.new("UIFlexItem", rightLine)
        rightFlex.FlexMode = Enum.UIFlexMode.Fill
        local rightGradient = Instance.new("UIGradient", rightLine)
        rightGradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 0.55)
        })
    end

    function window:AddTitle(tOptions)
        tOptions = tOptions or {}
        local text = type(tOptions) == "string" and tOptions or tOptions.Title or tOptions.title or tOptions.Text or tOptions.text or "Title"
        local titleSize = tOptions.Size or tOptions.size or 9
        local holder = Instance.new("Frame", winState.SidebarScroll)
        holder.Name = "Title"
        holder.Size = UDim2.new(1, 0, 0, 0)
        holder.AutomaticSize = Enum.AutomaticSize.Y
        holder.BackgroundTransparency = 1
        local pad = Instance.new("UIPadding", holder)
        pad.PaddingLeft = UDim.new(0, 6)
        pad.PaddingRight = UDim.new(0, 6)
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 4)
        local label = Instance.new("TextLabel", holder)
        label.Size = UDim2.new(1, 0, 0, 0)
        label.AutomaticSize = Enum.AutomaticSize.Y
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.Font = Enum.Font.GothamBold
        label.TextSize = titleSize
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextWrapped = true
        return holder
    end

    function window:AddLabel(labelOptions)
        local text = "Label"
        local size = 12
        if type(labelOptions) == "string" then
            text = labelOptions
        elseif type(labelOptions) == "table" then
            text = labelOptions.text or labelOptions.Text or text
            size = labelOptions.size or labelOptions.Size or size
        end
        size = tonumber(size) or 12
        local holder = Instance.new("Frame", winState.SidebarScroll)
        holder.Name = "Label"
        holder.Size = UDim2.new(1, 0, 0, 0)
        holder.AutomaticSize = Enum.AutomaticSize.Y
        holder.BackgroundTransparency = 1
        local pad = Instance.new("UIPadding", holder)
        pad.PaddingLeft = UDim.new(0, 6)
        pad.PaddingRight = UDim.new(0, 6)
        pad.PaddingTop = UDim.new(0, 4)
        pad.PaddingBottom = UDim.new(0, 4)
        local label = Instance.new("TextLabel", holder)
        label.Name = "LabelText"
        label.Size = UDim2.new(1, 0, 0, 0)
        label.AutomaticSize = Enum.AutomaticSize.Y
        label.BackgroundTransparency = 1
        label.Text = tostring(text)
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.Font = Enum.Font.GothamMedium
        label.TextSize = size
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextWrapped = true
        local labelObj = {}
        labelObj.Frame = holder
        labelObj.Label = label
        function labelObj:SetText(newText)
            label.Text = tostring(newText or "")
        end
        function labelObj:SetSize(newSize)
            label.TextSize = tonumber(newSize) or label.TextSize
        end
        return labelObj
    end

    function window:label(labelOptions)
        return window:AddLabel(labelOptions)
    end

    winState.ContentHolder = Instance.new("Frame", winState.MainUI)
    winState.ContentHolder.Name = "ContentHolder"
    winState.ContentHolder.Size = UDim2.new(1, -(winState.sidebarWidth + 1), 1, -52)
    winState.ContentHolder.Position = UDim2.new(0, winState.sidebarWidth + 1, 0, 52)
    winState.ContentHolder.BackgroundTransparency = 1
    winState.ContentHolder.ClipsDescendants = true
    if winState.ContentHolder.DescendantAdded then
        local searchRefreshQueued = false
        winState.ContentHolder.DescendantAdded:Connect(function()
            if not winState.searchFtr or winState.searchQuery == "" or searchRefreshQueued then return end
            searchRefreshQueued = true
            task.delay(0.05, function()
                searchRefreshQueued = false
                winState.applySearch()
            end)
        end)
    end
    winState.dragging, winState.dragInput, winState.dragStart, winState.startPos = nil, nil, nil, nil
    winState.mainDragBtn = Instance.new("TextButton", winState.Header)
    winState.mainDragBtn.Name = "MainDragButton"
    winState.mainDragBtn.Size = UDim2.new(0, 28, 0, 28)
    winState.mainDragBtn.Position = UDim2.new(1, -36, 0.5, -14)
    winState.mainDragBtn.BackgroundColor3 = winState.currentTheme.ButtonBG
    winState.mainDragBtn.BackgroundTransparency = winState.bgTrans
    winState.mainDragBtn.BorderSizePixel = 0
    winState.mainDragBtn.AutoButtonColor = false
    winState.mainDragBtn.Text = ""
    winState.mainDragBtn.ZIndex = 7
    Instance.new("UICorner", winState.mainDragBtn).CornerRadius = UDim.new(0, 8)
    winState.mainDragIcon = Instance.new("ImageLabel", winState.mainDragBtn)
    winState.mainDragIcon.Name = "MainDragIcon"
    winState.mainDragIcon.Size = UDim2.new(0, 20, 0, 20)
    winState.mainDragIcon.Position = UDim2.new(0.5, -10, 0.5, -10)
    winState.mainDragIcon.BackgroundTransparency = 1
    winState.mainDragIcon.BorderSizePixel = 0
    winState.mainDragIcon.Active = false
    winState.mainDragIcon.Image = core.resolveIcon("move", "move")
    winState.mainDragIcon.ImageColor3 = winState.currentTheme.IconCl
    winState.mainDragIcon.ZIndex = 8
    winState.mainDragBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            winState.dragging = true
            winState.dragInput = input
            winState.dragStart = input.Position
            winState.startPos = winState.MainUI.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    winState.dragging = false
                end
            end)
        end
    end)

    winState.mainDragBtn.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            winState.dragInput = input
        end
    end)

    core.UIS.InputChanged:Connect(function(input)
        if input == winState.dragInput and winState.dragging then
            local delta = input.Position - winState.dragStart
            winState.MainUI.Position = UDim2.new(winState.startPos.X.Scale, winState.startPos.X.Offset + delta.X, winState.startPos.Y.Scale, winState.startPos.Y.Offset + delta.Y)
        end
    end)

    core.UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if winState.dragging then
                winState.dragging = false
            end
        end
    end)

    winState.resizeBtn = Instance.new("TextButton", winState.MainUI)
    winState.resizeBtn.Name = "ResizeButton"
    winState.resizeBtn.Size = UDim2.new(0, 25, 0, 25)
    winState.resizeBtn.Position = UDim2.new(1, 0, 1, 0)
    winState.resizeBtn.AnchorPoint = Vector2.new(1, 1)
    winState.resizeBtn.BackgroundTransparency = 1
    winState.resizeBtn.Text = ""
    winState.resizeBtn.ZIndex = 15
    winState.resizing, winState.resizeStart, winState.startScale = nil, nil, nil
    winState.resizeBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            winState.resizing = true
            winState.resizeStart = input.Position
            winState.startScale = winState.UIScale.Scale
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    winState.resizing = false
                end
            end)
        end
    end)

    core.UIS.InputChanged:Connect(function(input)
        if winState.resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - winState.resizeStart
            local newScale = math.clamp(winState.startScale + (delta.X / 350), 0.50, 2.50)
            winState.UIScale.Scale = newScale
        end
    end)

    winState.dragIcon = Instance.new("ImageButton", winState.ToggleUI)
    winState.dragIcon.Name = "DragIcon"
    winState.dragIcon.Size = UDim2.new(0, 18, 0, 18)
    winState.dragIcon.Position = UDim2.new(0, 8, 0.5, -9)
    winState.dragIcon.BackgroundTransparency = 1
    winState.dragIcon.BorderSizePixel = 0
    winState.dragIcon.Image = core.resolveIcon("move", "move")
    winState.dragIcon.ImageColor3 = winState.currentTheme.IconCl
    winState.toggleLine = Instance.new("Frame", winState.ToggleUI)
    winState.toggleLine.Name = "ToggleLine"
    winState.toggleLine.Size = UDim2.new(0, 1, 0, 18)
    winState.toggleLine.Position = UDim2.new(0, 30, 0.5, -9)
    winState.toggleLine.BackgroundColor3 = winState.currentTheme.Stroke
    winState.toggleLine.BorderSizePixel = 0
    winState.toggleLine.Visible = true
    winState.toggleLabel = Instance.new("TextLabel", winState.ToggleUI)
    winState.toggleLabel.Name = "ToggleLabel"
    winState.toggleLabel.Size = UDim2.new(1, -38, 1, 0)
    winState.toggleLabel.Position = UDim2.new(0, 38, 0, 0)
    winState.toggleLabel.BackgroundTransparency = 1
    winState.toggleLabel.Text = "Open UI"
    winState.toggleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    winState.toggleLabel.Font = Enum.Font.GothamBold
    winState.toggleLabel.TextSize = 13
    winState.toggleLabel.TextXAlignment = Enum.TextXAlignment.Left
    winState.toggleLabel.Visible = true
    winState.ToggleUI.Size = UDim2.new(0, 135, 0, 36)
    Instance.new("UICorner", winState.ToggleUI).CornerRadius = UDim.new(0, 8)
    winState.toggleClick = Instance.new("TextButton", winState.ToggleUI)
    winState.toggleClick.Name = "ToggleClick"
    winState.toggleClick.Size = UDim2.new(1, -38, 1, 0)
    winState.toggleClick.Position = UDim2.new(0, 38, 0, 0)
    winState.toggleClick.BackgroundTransparency = 1
    winState.toggleClick.Text = ""
    winState.toggleClick.MouseButton1Click:Connect(winState.showMainUI)
    winState.tDragging, winState.tDragInput, winState.tDragStart, winState.tStartPos = nil, nil, nil, nil
    winState.dragIcon.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            winState.tDragging = true
            winState.tDragStart = input.Position
            winState.tStartPos = winState.ToggleUI.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    winState.tDragging = false
                end
            end)
        end
    end)

    winState.dragIcon.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            winState.tDragInput = input
        end
    end)

    core.UIS.InputChanged:Connect(function(input)
        if input == winState.tDragInput and winState.tDragging then
            local delta = input.Position - winState.tDragStart
            local rawPos = UDim2.new(winState.tStartPos.X.Scale, winState.tStartPos.X.Offset + delta.X, winState.tStartPos.Y.Scale, winState.tStartPos.Y.Offset + delta.Y)
            local newPos = winState.clampTogglePos(rawPos)
            winState.ToggleUI.Position = newPos
            winState.savedTogglePos = newPos
        end
    end)

    core.UIS.InputBegan:Connect(function(input, processed)
        if not processed and input.KeyCode == window.ToggleKey then
            if winState.MainUI.Visible and winState.MainUI.GroupTransparency < 0.5 then
                winState.hideMainUI()
            else
                winState.showMainUI()
            end
        end
    end)

    winState.DestroyDialog = Instance.new("Frame")
    winState.DestroyDialog.Name = "DestroyDialog"
    winState.DestroyDialog.Size = UDim2.new(0, 260, 0, 120)
    winState.DestroyDialog.AnchorPoint = Vector2.new(0.5, 0.5)
    winState.DestroyDialog.Position = UDim2.new(0.5, 0, 0.5, 0)
    winState.DestroyDialog.BackgroundColor3 = winState.currentTheme.SectionBG
    winState.DestroyDialog.BackgroundTransparency = winState.bgTrans
    winState.DestroyDialog.BorderSizePixel = 0
    winState.DestroyDialog.Visible = false
    winState.DestroyDialog.ZIndex = 20
    winState.DestroyDialog.Parent = winState.MainUI
    Instance.new("UICorner", winState.DestroyDialog).CornerRadius = UDim.new(0, 10)
    winState.dialogStroke = winState.createStroke(winState.DestroyDialog)
    winState.dialogStroke.Color = winState.currentTheme.Stroke
    winState.dialogStroke.Thickness = 2
    winState.dialogText = Instance.new("TextLabel", winState.DestroyDialog)
    winState.dialogText.Size = UDim2.new(1, -20, 0, 40)
    winState.dialogText.Position = UDim2.new(0, 10, 0, 15)
    winState.dialogText.BackgroundTransparency = 1
    winState.dialogText.Text = "Destroy UI Library?"
    winState.dialogText.TextColor3 = Color3.fromRGB(255, 255, 255)
    winState.dialogText.Font = Enum.Font.GothamBold
    winState.dialogText.TextSize = 14
    winState.dialogText.ZIndex = 21
    winState.yesBtn = Instance.new("TextButton", winState.DestroyDialog)
    winState.yesBtn.Size = UDim2.new(0.4, 0, 0, 32)
    winState.yesBtn.Position = UDim2.new(0.08, 0, 1, -45)
    winState.yesBtn.BackgroundColor3 = Color3.fromRGB(180, 30, 30)
    winState.yesBtn.Text = "Yes"
    winState.yesBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    winState.yesBtn.Font = Enum.Font.GothamMedium
    winState.yesBtn.TextSize = 13
    winState.yesBtn.ZIndex = 21
    Instance.new("UICorner", winState.yesBtn).CornerRadius = UDim.new(0, 6)
    winState.noBtn = Instance.new("TextButton", winState.DestroyDialog)
    winState.noBtn.Size = UDim2.new(0.4, 0, 0, 32)
    winState.noBtn.Position = UDim2.new(0.52, 0, 1, -45)
    winState.noBtn.BackgroundColor3 = winState.currentTheme.ButtonBG
    winState.noBtn.BackgroundTransparency = winState.bgTrans
    winState.noBtn.Text = "No"
    winState.noBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
    winState.noBtn.Font = Enum.Font.GothamMedium
    winState.noBtn.TextSize = 13
    winState.noBtn.ZIndex = 21
    Instance.new("UICorner", winState.noBtn).CornerRadius = UDim.new(0, 6)
    winState.noStroke = winState.createStroke(winState.noBtn)
    winState.noStroke.Color = winState.currentTheme.Stroke
    winState.noStroke.Thickness = 1
    function window:destroy()
        if winState.addbacksound then
            local s = Instance.new("Sound", game.SoundService)
            s.SoundId = "rbxassetid://111617177185247"
            s.Volume = 2
            s:Play()
        end

        local t1 = winState.tweenFade(winState.MainUI, 0, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.In))
        t1.Completed:Connect(function()
            if winState.blurConn then winState.blurConn:Disconnect() end
            if winState.blurEffect then winState.blurEffect:Destroy() end
            core.ScreenGui:Destroy()
        end)
    end

    winState.yesBtn.MouseButton1Click:Connect(function()
        window:destroy()
    end)

    winState.noBtn.MouseButton1Click:Connect(function()
        winState.DestroyDialog.Visible = false
    end)

    winState.redBtn = Instance.new("TextButton", winState.Header)
    winState.redBtn.Name = "DestroyButton"
    winState.redBtn.Size = UDim2.new(0, 16, 0, 16)
    winState.redBtn.Position = UDim2.new(1, -58, 0.5, -8)
    winState.redBtn.BackgroundColor3 = Color3.fromRGB(180, 30, 30)
    winState.redBtn.Text = ""
    winState.redBtn.ZIndex = 7
    Instance.new("UICorner", winState.redBtn).CornerRadius = UDim.new(1, 0)
    winState.yellowBtn = Instance.new("TextButton", winState.Header)
    winState.yellowBtn.Name = "ToggleButton"
    winState.yellowBtn.Size = UDim2.new(0, 16, 0, 16)
    winState.yellowBtn.Position = UDim2.new(1, -80, 0.5, -8)
    winState.yellowBtn.BackgroundColor3 = Color3.fromRGB(220, 180, 20)
    winState.yellowBtn.Text = ""
    winState.yellowBtn.ZIndex = 7
    Instance.new("UICorner", winState.yellowBtn).CornerRadius = UDim.new(1, 0)
    winState.yellowBtn.MouseButton1Click:Connect(winState.hideMainUI)
    winState.redBtn.MouseButton1Click:Connect(function()
        winState.DestroyDialog.Visible = true
    end)

    winState.makeButton = function(name, iconValue, tabName)
        local btn = Instance.new("ImageButton")
        btn.Name = name
        btn.Size = winState.tabBtnVersion == "v2" and UDim2.new(1, -12, 0, 36) or UDim2.new(0, 50, 0, 50)
        btn.BackgroundColor3 = winState.currentTheme.ButtonBG
        btn.BackgroundTransparency = winState.bgTrans
        btn.AutoButtonColor = false
        btn.ZIndex = 6
        btn.Parent = winState.SidebarScroll
        local corner = Instance.new("UICorner", btn)
        corner.CornerRadius = UDim.new(0, winState.tabBtnVersion == "v2" and 6 or 10)
        local stroke = winState.createStroke(btn)
        stroke.Color = winState.currentTheme.Stroke
        stroke.Thickness = 1
        local iconImg = Instance.new("ImageLabel", btn)
        iconImg.Name = "Icon"
        iconImg.Size = winState.tabBtnVersion == "v2" and UDim2.new(0, 18, 0, 18) or UDim2.new(0, 26, 0, 26)
        iconImg.AnchorPoint = winState.tabBtnVersion == "v2" and Vector2.new(0, 0.5) or Vector2.new(0.5, 0.5)
        iconImg.Position = winState.tabBtnVersion == "v2" and UDim2.new(0, 10, 0.5, 0) or UDim2.new(0.5, 0, 0.5, 0)
        iconImg.BackgroundTransparency = 1
        iconImg.Image = core.resolveIcon(iconValue, "code")
        iconImg.ImageColor3 = winState.currentTheme.IconCl
        iconImg.ZIndex = 6
        local buttonLabel = nil
        if winState.tabBtnVersion == "v2" then
            buttonLabel = Instance.new("TextLabel", btn)
            buttonLabel.Name = "TabName"
            buttonLabel.Size = UDim2.new(1, -42, 1, 0)
            buttonLabel.Position = UDim2.new(0, 36, 0, 0)
            buttonLabel.BackgroundTransparency = 1
            buttonLabel.Text = tabName or name
            buttonLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
            buttonLabel.Font = Enum.Font.GothamMedium
            buttonLabel.TextSize = 12
            buttonLabel.TextXAlignment = Enum.TextXAlignment.Left
            buttonLabel.TextTruncate = Enum.TextTruncate.AtEnd
            buttonLabel.ZIndex = 6
        end

        return btn, iconImg, buttonLabel
    end

    function window:AddTag(tagOptions)
        tagOptions = tagOptions or {}
        local tagTitle = tagOptions.title or "Tag"
        local tagColor = tagOptions.color or Color3.fromRGB(40, 40, 40)
        local canClick = tagOptions.getclick or false
        local callback = tagOptions.callback or function() end
        local tagIcon = tagOptions.icon
        winState.totalTags = winState.totalTags + 1
        local tagBtn = Instance.new("TextButton", winState.TagContainer)
        tagBtn.Name = tagTitle .. "Tag"
        tagBtn.Size = UDim2.new(0, 0, 0, 22)
        tagBtn.AutomaticSize = Enum.AutomaticSize.X
        tagBtn.BackgroundColor3 = tagColor
        tagBtn.BackgroundTransparency = winState.bgTrans
        tagBtn.Text = ""
        local tagLayoutItem = Instance.new("UIListLayout", tagBtn)
        tagLayoutItem.FillDirection = Enum.FillDirection.Horizontal
        tagLayoutItem.SortOrder = Enum.SortOrder.LayoutOrder
        tagLayoutItem.Padding = UDim.new(0, 4)
        tagLayoutItem.VerticalAlignment = Enum.VerticalAlignment.Center
        local tagPadding = Instance.new("UIPadding", tagBtn)
        tagPadding.PaddingLeft = UDim.new(0, 8)
        tagPadding.PaddingRight = UDim.new(0, 8)
        local tagCorner = Instance.new("UICorner", tagBtn)
        tagCorner.CornerRadius = UDim.new(0, 6)
        local tagStroke = winState.createStroke(tagBtn)
        tagStroke.Color = winState.currentTheme.Stroke
        tagStroke.Thickness = 1
        if tagIcon then
            local iconImg = Instance.new("ImageLabel", tagBtn)
            iconImg.Name = "TagIcon"
            iconImg.Size = UDim2.new(0, 12, 0, 12)
            iconImg.BackgroundTransparency = 1
            iconImg.Image = core.resolveIcon(tagIcon, "code")
            iconImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
            iconImg.LayoutOrder = 1
        end

        local textLabel = Instance.new("TextLabel", tagBtn)
        textLabel.Name = "TagText"
        textLabel.Size = UDim2.new(0, 0, 1, 0)
        textLabel.AutomaticSize = Enum.AutomaticSize.X
        textLabel.BackgroundTransparency = 1
        textLabel.Text = tagTitle
        textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        textLabel.Font = Enum.Font.GothamBold
        textLabel.TextSize = 11
        textLabel.LayoutOrder = 2
        if canClick then
            tagBtn.MouseButton1Click:Connect(callback)
            tagBtn.AutoButtonColor = true
        else
            tagBtn.Active = false
            tagBtn.AutoButtonColor = false
        end

        return tagBtn
    end

    function window:SetOpenGui(cfg)
        cfg = cfg or {}
        local title = cfg.title or cfg.Title or winState.windowTitle or "Open UI"
        local iconName = cfg.icon or cfg.Icon or "code"
        local version = cfg.version or cfg.Version or winState.openGuiVersion or "v1"
        if type(version) == "number" then version = "v" .. tostring(version) end
        version = tostring(version):lower()
        if version ~= "v2" then version = "v1" end
        winState.openGuiVersion = version
        winState.openGuiTitle = title
        winState.openGuiIcon = iconName
        local iconResolved = core.resolveIcon(iconName, "code")
        local moveIcon = core.resolveIcon("move", "move")
        winState.dragIcon.Image = moveIcon
        winState.dragIcon.Size = UDim2.new(0, 18, 0, 18)
        winState.dragIcon.Position = UDim2.new(0, 8, 0.5, -9)
        winState.dragIcon.BackgroundTransparency = 1
        winState.dragIcon.BorderSizePixel = 0
        for _, c in ipairs(winState.dragIcon:GetChildren()) do
            if c:IsA("UIStroke") or c:IsA("UICorner") then
                c:Destroy()
            end
        end

        winState.dragIcon.ImageColor3 = winState.currentTheme.IconCl
        local apiIcon = winState.ToggleUI:FindFirstChild("ApiIcon")
        if not apiIcon then
            apiIcon = Instance.new("ImageLabel", winState.ToggleUI)
            apiIcon.Name = "ApiIcon"
            apiIcon.BackgroundTransparency = 1
            apiIcon.BorderSizePixel = 0
        end

        apiIcon.Size = UDim2.new(0, 18, 0, 18)
        apiIcon.Position = UDim2.new(0, 38, 0.5, -9)
        apiIcon.Image = iconResolved
        apiIcon.ImageColor3 = winState.currentTheme.IconCl
        apiIcon.Visible = true
        for _, c in ipairs(apiIcon:GetChildren()) do
            if c:IsA("UIStroke") then c:Destroy() end
        end

        winState.toggleLabel.Text = title
        winState.toggleLabel.Position = UDim2.new(0, 62, 0, 0)
        winState.toggleLabel.Size = UDim2.new(1, -68, 1, 0)
        winState.toggleLabel.Visible = true
        winState.ToggleUI.Size = UDim2.new(0, 135, 0, 36)
        for _, child in ipairs(winState.ToggleUI:GetChildren()) do
            if child:IsA("UICorner") then
                child.CornerRadius = UDim.new(0, 8)
            end
        end

        winState.toggleLine.Visible = true
        winState.toggleLine.Position = UDim2.new(0, 30, 0.5, -9)
        winState.toggleLine.Size = UDim2.new(0, 1, 0, 18)
        winState.MacBubble.BackgroundColor3 = winState.currentTheme.MainBG
        winState.MacBubble.BackgroundTransparency = winState.bgTrans
        winState.MacBubbleStroke.Color = winState.currentTheme.Stroke
        winState.MacBubbleStroke.Thickness = 2
        winState.MacBubbleStroke.Enabled = true
        winState.MacBubbleLine.BackgroundColor3 = winState.currentTheme.Stroke
        winState.MacProfile.BackgroundColor3 = winState.currentTheme.SectionBG
        if core.LocalPlayer.UserId then
            winState.MacProfile.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(core.LocalPlayer.UserId) .. "&w=100&h=100"
        else
            winState.MacProfile.Image = core.resolveIcon("user", "user")
            winState.MacProfile.ImageColor3 = winState.currentTheme.IconCl
        end

        winState.MacProfileStroke.Color = winState.currentTheme.Stroke
        winState.MacProfileStroke.Enabled = true
        winState.MacProfileLine.BackgroundColor3 = winState.currentTheme.Stroke
        winState.MacProfileLine.Visible = true
        winState.MacOpenButton.Text = title
        winState.MacOpenButton.BackgroundColor3 = winState.currentTheme.ButtonBG
        winState.MacOpenButton.BackgroundTransparency = winState.bgTrans
        winState.MacOpenStroke.Color = winState.currentTheme.Stroke
        winState.MacOpenStroke.Enabled = true
        local mainOpen = winState.MainUI.Visible and winState.MainUI.GroupTransparency < 0.5
        winState.macBubbleLocked = mainOpen
        winState.macBubbleHidden = winState.loadingBlurActive and true or false
        if version == "v2" then
            winState.ToggleUI.Visible = false
            winState.updateMacBubble()
        else
            winState.updateMacBubble()
            if winState.macBubbleHidden or mainOpen then
                winState.ToggleUI.Visible = false
                winState.ToggleUI.Position = UDim2.new(-0.5, 0, winState.savedTogglePos.Y.Scale, winState.savedTogglePos.Y.Offset)
                winState.applyFade(winState.ToggleUI, 0, false)
            else
                winState.savedTogglePos = winState.clampTogglePos(winState.savedTogglePos)
                winState.ToggleUI.Visible = true
                winState.ToggleUI.Position = winState.savedTogglePos
                winState.applyFade(winState.ToggleUI, 1, false)
            end
        end
    end

    function window:CloseUi()
        if not winState.MainUI.Visible and not winState.ToggleUI.Visible and not winState.MacBubbleLine.Visible then
            return
        end

        local mainWasVisible = winState.MainUI.Visible
        local toggleWasVisible = winState.ToggleUI.Visible
        winState.macBubbleHidden = true
        winState.macBubbleOpen = false
        winState.updateMacBubble()
        local closeTween = nil
        if mainWasVisible then
            core.TweenService:Create(winState.MainUI, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1.5, 0)}):Play()
            closeTween = winState.tweenFade(winState.MainUI, 0, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
        end

        if toggleWasVisible then
            core.TweenService:Create(winState.ToggleUI, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(-0.5, 0,
winState.savedTogglePos.Y.Scale, winState.savedTogglePos.Y.Offset)}):Play()
            closeTween = winState.tweenFade(winState.ToggleUI, 0, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
        end

        if closeTween then
            closeTween.Completed:Connect(function()
                winState.MainUI.Visible = false
                winState.ToggleUI.Visible = false
            end)
        else
            task.delay(0.5, function()
                winState.MainUI.Visible = false
                winState.ToggleUI.Visible = false
            end)
        end
    end

    function window:OpenUi()
        if winState.MainUI.Visible and winState.MainUI.GroupTransparency == 0 then
            winState.ToggleUI.Visible = false
            winState.ToggleUI.Position = UDim2.new(-0.5, 0, winState.savedTogglePos.Y.Scale, winState.savedTogglePos.Y.Offset)
            winState.applyFade(winState.ToggleUI, 0, false)
            winState.macBubbleLocked = true
            winState.macBubbleHidden = false
            winState.updateMacBubble()
            return
        end

        winState.macBubbleLocked = true
        winState.macBubbleHidden = false
        winState.updateMacBubble()
        winState.ToggleUI.Visible = false
        winState.ToggleUI.Position = UDim2.new(-0.5, 0, winState.savedTogglePos.Y.Scale, winState.savedTogglePos.Y.Offset)
        winState.applyFade(winState.ToggleUI, 0, false)
        winState.MainUI.Visible = true
        winState.MainUI.Position = UDim2.new(0.5, 0, 1.5, 0)
        winState.applyFade(winState.MainUI, 0, false)
        core.TweenService:Create(winState.MainUI, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0.6, 0)}):Play()
        winState.tweenFade(winState.MainUI, 1, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
        winState.playInitSound()
    end

    winState.makeElementMethods = function(containerFrame)
        local function addTitleFunc(tOptions)
            tOptions = tOptions or {}
            local text = type(tOptions) == "string" and tOptions or tOptions.Title or tOptions.title or tOptions.Text or tOptions.text or "Title"
            local titleSize = tOptions.Size or tOptions.size or 14
            local titleFrame = Instance.new("Frame", containerFrame)
            titleFrame.Name = "Title"
            titleFrame.Size = UDim2.new(1, 0, 0, 0)
            titleFrame.AutomaticSize = Enum.AutomaticSize.Y
            titleFrame.BackgroundTransparency = 1
            local pad = Instance.new("UIPadding", titleFrame)
            pad.PaddingLeft = UDim.new(0, 2)
            pad.PaddingTop = UDim.new(0, 4)
            pad.PaddingBottom = UDim.new(0, 2)
            local label = Instance.new("TextLabel", titleFrame)
            label.Size = UDim2.new(1, 0, 0, 0)
            label.AutomaticSize = Enum.AutomaticSize.Y
            label.BackgroundTransparency = 1
            label.Text = text
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.Font = Enum.Font.GothamBold
            label.TextSize = titleSize
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.TextWrapped = true
            return titleFrame
        end

        local function addLabelFunc(labelOptions)
            local text = "Label"
            local size = 12
            if type(labelOptions) == "string" then
                text = labelOptions
            elseif type(labelOptions) == "table" then
                text = labelOptions.text or labelOptions.Text or text
                size = labelOptions.size or labelOptions.Size or size
            end
            size = tonumber(size) or 12
            local holder = Instance.new("Frame", containerFrame)
            holder.Name = "Label"
            holder.Size = UDim2.new(1, 0, 0, 0)
            holder.AutomaticSize = Enum.AutomaticSize.Y
            holder.BackgroundTransparency = 1
            local pad = Instance.new("UIPadding", holder)
            pad.PaddingLeft = UDim.new(0, 2)
            pad.PaddingRight = UDim.new(0, 2)
            pad.PaddingTop = UDim.new(0, 2)
            pad.PaddingBottom = UDim.new(0, 2)
            local label = Instance.new("TextLabel", holder)
            label.Name = "LabelText"
            label.Size = UDim2.new(1, 0, 0, 0)
            label.AutomaticSize = Enum.AutomaticSize.Y
            label.BackgroundTransparency = 1
            label.Text = tostring(text)
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.Font = Enum.Font.GothamMedium
            label.TextSize = size
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.TextWrapped = true
            local labelObj = {}
            labelObj.Frame = holder
            labelObj.Label = label
            function labelObj:SetText(newText)
                label.Text = tostring(newText or "")
            end
            function labelObj:SetSize(newSize)
                label.TextSize = tonumber(newSize) or label.TextSize
            end
            return labelObj
        end

        local methods = {}
        local pendingGroupRow = nil
        function methods:AddTitle(tOptions)
            return addTitleFunc(tOptions)
        end

        function methods:AddLabel(labelOptions)
            return addLabelFunc(labelOptions)
        end

        function methods:label(labelOptions)
            return addLabelFunc(labelOptions)
        end

        function methods:AddGroup(gCfg)
            gCfg = gCfg or {}
            local side = gCfg.side or gCfg.Side or "left"
            if type(side) == "string" then side = side:lower() end
            if side ~= "left" and side ~= "right" then side = "left" end
            if not pendingGroupRow or pendingGroupRow[side] then
                local cardFrame = nil
                local tabScroll = nil
                local cur = containerFrame
                while cur do
                    if cur.Name == "Card" then
                        cardFrame = cur
                        tabScroll = cur:FindFirstChild("Scroll")
                        break
                    end

                    cur = cur.Parent
                end

                local pageFrame = nil
                if cardFrame then pageFrame = cardFrame.Parent end
                local isTabLevel = containerFrame.Name == "Scroll"
                local groupRow = Instance.new("Frame", containerFrame)
                groupRow.Name = "GroupRow"
                groupRow.BackgroundColor3 = winState.currentTheme.SectionBG
                groupRow.BackgroundTransparency = 1
                groupRow.BorderSizePixel = 0
                groupRow.ClipsDescendants = false
                local groupCorner = Instance.new("UICorner", groupRow)
                groupCorner.CornerRadius = UDim.new(0, 6)
                local groupStroke = winState.createStroke(groupRow, true)
                groupStroke.Color = winState.currentTheme.Stroke
                groupStroke.Thickness = 1
                groupStroke.Enabled = false
                local function makeGroupSide(name)
                    local sideScroll = Instance.new("ScrollingFrame", groupRow)
                    sideScroll.Name = name
                    sideScroll.BackgroundTransparency = 1
                    sideScroll.BorderSizePixel = 0
                    sideScroll.ScrollBarThickness = 3
                    sideScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
                    sideScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
                    sideScroll.ClipsDescendants = true
                    local sideContent = Instance.new("Frame", sideScroll)
                    sideContent.Name = name.."Content"
                    sideContent.Size = UDim2.new(1, 0, 0, 0)
                    sideContent.AutomaticSize = Enum.AutomaticSize.Y
                    sideContent.BackgroundTransparency = 1
                    sideContent.BorderSizePixel = 0
                    local sidePad = Instance.new("UIPadding", sideContent)
                    sidePad.PaddingLeft = UDim.new(0, 6)
                    sidePad.PaddingRight = UDim.new(0, 6)
                    sidePad.PaddingTop = UDim.new(0, 2)
                    sidePad.PaddingBottom = UDim.new(0, 6)
                    local sideLayout = Instance.new("UIListLayout", sideContent)
                    sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
                    sideLayout.Padding = UDim.new(0, 6)
                    return sideScroll, sideContent
                end

                local leftContainer, leftContent = makeGroupSide("GroupLeft")
                local rightContainer, rightContent = makeGroupSide("GroupRight")
                local middleLine = Instance.new("Frame", groupRow)
                middleLine.Name = "GroupMiddleLine"
                middleLine.BackgroundColor3 = winState.currentTheme.Stroke
                middleLine.BorderSizePixel = 0
                middleLine.Visible = winState.useStrokeUi
                middleLine.ZIndex = 2
                local rowData = {Row = groupRow, Left = leftContent, Right = rightContent, LeftScroll = leftContainer, RightScroll = rightContainer, Line = middleLine, left = false, right = false, leftHasSection = false, rightHasSection = false, leftHasContent = false, rightHasContent = false, Mode = "full"}
                local function updateGroupLine()
                    local onlyOneSide = (rowData.leftHasContent and not rowData.rightHasContent) or (rowData.rightHasContent and not rowData.leftHasContent)
                    if winState.searchQuery and winState.searchQuery ~= "" then
                        onlyOneSide = rowData.SearchLeftVisible ~= rowData.SearchRightVisible
                    end

                    local pageVisible = not pageFrame or pageFrame.Visible
                    local rowVisible = not (winState.searchQuery and winState.searchQuery ~= "") or groupRow.Visible
                    rowData.Line.Visible = (not onlyOneSide) and pageVisible and rowVisible and winState.useStrokeUi
                end

                rowData.UpdateLine = updateGroupLine
                table.insert(winState.searchGroups, rowData)
                winState.searchGroupByRow[groupRow] = rowData

                local function updateMiddleLine()
                    if rowData.Mode == "full" then
                        local scale = winState.UIScale.Scale
                        if not scale or scale <= 0 then scale = 1 end
                        local mainPos = winState.MainUI.AbsolutePosition
                        local rowPos = groupRow.AbsolutePosition
                        local rowSize = groupRow.AbsoluteSize
                        local centerX = (rowPos.X - mainPos.X) / scale + (rowSize.X / scale) / 2
                        local topY = 62
                        local bottomY = 350
                        if cardFrame then
                            local cardPos = cardFrame.AbsolutePosition
                            local cardSize = cardFrame.AbsoluteSize
                            topY = (cardPos.Y - mainPos.Y) / scale
                            bottomY = topY + cardSize.Y / scale
                        end

                        if middleLine.Parent ~= winState.MainUI then middleLine.Parent = winState.MainUI end
                        middleLine.Position = UDim2.new(0, centerX - 0.5, 0, topY)
                        middleLine.Size = UDim2.new(0, 1, 0, bottomY - topY)
                    else
                        if middleLine.Parent ~= groupRow then middleLine.Parent = groupRow end
                        middleLine.Position = UDim2.new(0.5, -0.5, 0, 6)
                        middleLine.Size = UDim2.new(0, 1, 1, -12)
                    end

                    updateGroupLine()
                end

                local function watchSideContent(content, sideName)
                    content.ChildAdded:Connect(function(child)
                        if child:IsA("GuiObject") then
                            rowData[sideName.."HasContent"] = true
                            local function checkSection()
                                if child.Name:match("Section$") then
                                    rowData[sideName.."HasSection"] = true
                                    updateGroupLine()
                                end
                            end

                            checkSection()
                            child:GetPropertyChangedSignal("Name"):Connect(checkSection)
                            updateGroupLine()
                        end
                    end)
                end

                watchSideContent(leftContent, "left")
                watchSideContent(rightContent, "right")
                local function hasOtherElement()
                    for _, child in ipairs(containerFrame:GetChildren()) do
                        if child ~= groupRow then
                            local className = child.ClassName
                            if className ~= "UIPadding" and className ~= "UIListLayout" and className ~= "UICorner" and className ~= "UIStroke" and className ~= "UIGradient" and className ~= "UIScale" then
                                return true
                            end
                        end
                    end

                    return false
                end

                local function contentHeight()
                    local scale = winState.UIScale.Scale
                    if not scale or scale <= 0 then scale = 1 end
                    local leftH = leftContent.AbsoluteSize.Y / scale
                    local rightH = rightContent.AbsoluteSize.Y / scale
                    return math.max(leftH, rightH)
                end

                local function applyGroupMode()
                    local other = hasOtherElement()
                    if isTabLevel and not other then
                        rowData.Mode = "full"
                        groupRow.BackgroundTransparency = 1
                        groupRow.ClipsDescendants = false
                        groupStroke.Enabled = false
                        leftContainer.Position = UDim2.new(0, 0, 0, 0)
                        leftContainer.Size = UDim2.new(0.5, -4, 1, 0)
                        leftContainer.ScrollBarThickness = 3
                        rightContainer.Position = UDim2.new(0.5, 4, 0, 0)
                        rightContainer.Size = UDim2.new(0.5, -4, 1, 0)
                        rightContainer.ScrollBarThickness = 3
                        local height = 350
                        if tabScroll then
                            local scale = winState.UIScale.Scale
                            if not scale or scale <= 0 then scale = 1 end
                            local hh = tabScroll.AbsoluteSize.Y / scale
                            if hh and hh > 0 then
                                local padTop = 0
                                local padBottom = 0
                                local scrollPad = tabScroll:FindFirstChildOfClass("UIPadding")
                                if scrollPad then
                                    padTop = scrollPad.PaddingTop.Offset
                                    padBottom = scrollPad.PaddingBottom.Offset
                                end

                                height = math.max(100, hh - padTop - padBottom)
                            end
                        end

                        groupRow.Size = UDim2.new(1, 0, 0, height)
                    else
                        local height = contentHeight()
                        if other then
                            rowData.Mode = "container"
                            groupRow.BackgroundTransparency = winState.bgTrans
                            groupRow.ClipsDescendants = true
                            groupStroke.Enabled = winState.useStrokeUi
                            leftContainer.Position = UDim2.new(0, 6, 0, 6)
                            leftContainer.Size = UDim2.new(0.5, -10, 0, height)
                            rightContainer.Position = UDim2.new(0.5, 4, 0, 6)
                            rightContainer.Size = UDim2.new(0.5, -10, 0, height)
                            groupRow.Size = UDim2.new(1, 0, 0, height + 12)
                        else
                            rowData.Mode = "auto"
                            groupRow.BackgroundTransparency = 1
                            groupRow.ClipsDescendants = false
                            groupStroke.Enabled = false
                            leftContainer.Position = UDim2.new(0, 0, 0, 0)
                            leftContainer.Size = UDim2.new(0.5, -4, 0, height)
                            rightContainer.Position = UDim2.new(0.5, 4, 0, 0)
                            rightContainer.Size = UDim2.new(0.5, -4, 0, height)
                            groupRow.Size = UDim2.new(1, 0, 0, height)
                        end

                        leftContainer.ScrollBarThickness = 0
                        rightContainer.ScrollBarThickness = 0
                    end

                    updateMiddleLine()
                end

                rowData.ApplyMode = applyGroupMode
                applyGroupMode()
                containerFrame.ChildAdded:Connect(function(child)
                    if child ~= groupRow then
                        applyGroupMode()
                    end
                end)
                containerFrame.ChildRemoved:Connect(function(child)
                    if child ~= groupRow then
                        applyGroupMode()
                    end
                end)
                leftContent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    if rowData.Mode ~= "full" then
                        applyGroupMode()
                    end
                end)
                rightContent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    if rowData.Mode ~= "full" then
                        applyGroupMode()
                    end
                end)
                if tabScroll then
                    tabScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyGroupMode)
                end

                winState.UIScale:GetPropertyChangedSignal("Scale"):Connect(applyGroupMode)
                groupRow:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
                    if rowData.Mode == "full" then updateMiddleLine() end
                end)
                groupRow:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    if rowData.Mode == "full" then updateMiddleLine() end
                end)
                if cardFrame then
                    cardFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
                        if rowData.Mode == "full" then updateMiddleLine() end
                    end)
                    cardFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                        if rowData.Mode == "full" then updateMiddleLine() end
                    end)
                end

                if pageFrame then
                    pageFrame:GetPropertyChangedSignal("Visible"):Connect(updateGroupLine)
                end

                pendingGroupRow = rowData
            end

            local targetContainer = nil
            if side == "left" then
                pendingGroupRow.left = true
                targetContainer = pendingGroupRow.Left
            else
                pendingGroupRow.right = true
                targetContainer = pendingGroupRow.Right
            end

            if pendingGroupRow.left and pendingGroupRow.right then
                pendingGroupRow = nil
            end

            return winState.makeElementMethods(targetContainer)
        end

        function methods:AddSection(cfg)
            cfg = cfg or {}
            local title = cfg.title or ""
            local iconValue = cfg.icon or ""
            local opened = cfg.opened
            if opened == nil then opened = true end
            local sectionBox = Instance.new("Frame", containerFrame)
            sectionBox.Name = (title ~= "" and title or "Section").."Section"
            sectionBox.BackgroundColor3 = winState.currentTheme.SectionBG
            sectionBox.BackgroundTransparency = winState.bgTrans
            sectionBox.BorderSizePixel = 0
            sectionBox.ClipsDescendants = true
            sectionBox.Size = UDim2.new(1, 0, 0, 0)
            sectionBox.AutomaticSize = Enum.AutomaticSize.Y
            Instance.new("UICorner", sectionBox).CornerRadius = UDim.new(0, 6)
            local stroke = winState.createStroke(sectionBox, true)
            stroke.Color = winState.currentTheme.Stroke
            stroke.Thickness = 1
            local boxList = Instance.new("UIListLayout", sectionBox)
            boxList.SortOrder = Enum.SortOrder.LayoutOrder
            boxList.Padding = UDim.new(0, 0)
            local headerBtn = Instance.new("TextButton", sectionBox)
            headerBtn.Name = "Header"
            headerBtn.Size = UDim2.new(1, 0, 0, 38)
            headerBtn.BackgroundTransparency = 1
            headerBtn.Text = ""
            headerBtn.LayoutOrder = 1
            headerBtn.AutoButtonColor = false
            headerBtn.ClipsDescendants = true
            local hPad = Instance.new("UIPadding", headerBtn)
            hPad.PaddingLeft = UDim.new(0, 10)
            hPad.PaddingRight = UDim.new(0, 10)
            local leftIcon = Instance.new("ImageLabel", headerBtn)
            leftIcon.Name = "LeftIcon"
            leftIcon.Size = UDim2.new(0, 18, 0, 18)
            leftIcon.Position = UDim2.new(0, 0, 0.5, -9)
            leftIcon.BackgroundTransparency = 1
            leftIcon.Image = core.resolveIcon(iconValue, "section")
            leftIcon.ImageColor3 = winState.currentTheme.IconCl
            leftIcon.Visible = iconValue ~= ""
            local titleLabel = Instance.new("TextLabel", headerBtn)
            titleLabel.Name = "Title"
            titleLabel.BackgroundTransparency = 1
            titleLabel.Position = UDim2.new(0, iconValue ~= "" and 26 or 0, 0, 0)
            titleLabel.Size = UDim2.new(1, -40, 1, 0)
            titleLabel.Font = Enum.Font.GothamMedium
            titleLabel.TextSize = 13
            titleLabel.TextColor3 = Color3.fromRGB(235, 235, 235)
            titleLabel.TextXAlignment = Enum.TextXAlignment.Left
            titleLabel.Text = title ~= "" and title or "Section"
            local chevron = Instance.new("ImageLabel", headerBtn)
            chevron.Name = "Chevron"
            chevron.Size = UDim2.new(0, 16, 0, 16)
            chevron.AnchorPoint = Vector2.new(1, 0.5)
            chevron.Position = UDim2.new(1, 0, 0.5, 0)
            chevron.BackgroundTransparency = 1
            chevron.Image = opened and core.resolveIcon("chevron-up", "chevron-up") or core.resolveIcon("chevron-down", "chevron-down")
            chevron.ImageColor3 = Color3.fromRGB(180, 180, 180)
            local content = Instance.new("Frame", sectionBox)
            content.Name = "Content"
            content.Size = UDim2.new(1, 0, 0, 0)
            content.AutomaticSize = opened and Enum.AutomaticSize.Y or Enum.AutomaticSize.None
            content.BackgroundTransparency = 1
            content.LayoutOrder = 2
            content.ClipsDescendants = true
            content.Visible = opened
            local cPad = Instance.new("UIPadding", content)
            cPad.PaddingLeft = UDim.new(0, 6)
            cPad.PaddingRight = UDim.new(0, 6)
            cPad.PaddingTop = UDim.new(0, 2)
            cPad.PaddingBottom = UDim.new(0, 6)
            local cLayout = Instance.new("UIListLayout", content)
            cLayout.SortOrder = Enum.SortOrder.LayoutOrder
            cLayout.Padding = UDim.new(0, 6)
            local isOpen = opened
            local tweening = false
            local function toggleSection()
                if tweening then return end
                tweening = true
                isOpen = not isOpen
                chevron.Image = isOpen and core.resolveIcon("chevron-up", "chevron-up") or core.resolveIcon("chevron-down", "chevron-down")
                if isOpen then
                    content.Visible = true
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, 0)
                    local target = cLayout.AbsoluteContentSize.Y + cPad.PaddingTop.Offset + cPad.PaddingBottom.Offset
                    local tw = core.TweenService:Create(content, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0,
target)})
                    tw:Play()
                    tw.Completed:Wait()
                    content.AutomaticSize = Enum.AutomaticSize.Y
                    content.Size = UDim2.new(1, 0, 0, 0)
                    tweening = false
                else
                    local cur = cLayout.AbsoluteContentSize.Y + cPad.PaddingTop.Offset + cPad.PaddingBottom.Offset
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, cur)
                    task.wait()
                    local tw = core.TweenService:Create(content, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0,
0)})
                    tw:Play()
                    tw.Completed:Wait()
                    content.Visible = false
                    tweening = false
                end
            end

            headerBtn.MouseButton1Click:Connect(toggleSection)
            local contentMethods = winState.makeElementMethods(content)
            contentMethods._SectionBox = sectionBox
            return contentMethods
        end

        methods.section = methods.AddSection
        function methods:AddTabbox()
            local tabboxBox = Instance.new("Frame", containerFrame)
            tabboxBox.Name = "Tabbox"
            tabboxBox.BackgroundColor3 = winState.currentTheme.SectionBG
            tabboxBox.BackgroundTransparency = winState.bgTrans
            tabboxBox.BorderSizePixel = 0
            tabboxBox.ClipsDescendants = true
            tabboxBox.Size = UDim2.new(1, 0, 0, 0)
            tabboxBox.AutomaticSize = Enum.AutomaticSize.Y
            Instance.new("UICorner", tabboxBox).CornerRadius = UDim.new(0, 6)
            local tabboxStroke = winState.createStroke(tabboxBox, true)
            tabboxStroke.Color = winState.currentTheme.Stroke
            tabboxStroke.Thickness = 1
            local boxLayout = Instance.new("UIListLayout", tabboxBox)
            boxLayout.SortOrder = Enum.SortOrder.LayoutOrder
            local subTabBar = Instance.new("Frame", tabboxBox)
            subTabBar.Name = "SubTabBar"
            subTabBar.Size = UDim2.new(1, 0, 0, 0)
            subTabBar.AutomaticSize = Enum.AutomaticSize.Y
            subTabBar.BackgroundTransparency = 1
            subTabBar.LayoutOrder = 1
            local subTabPad = Instance.new("UIPadding", subTabBar)
            subTabPad.PaddingLeft = UDim.new(0, 6)
            subTabPad.PaddingRight = UDim.new(0, 6)
            subTabPad.PaddingTop = UDim.new(0, 6)
            subTabPad.PaddingBottom = UDim.new(0, 6)
            local subTabLayout = Instance.new("UIListLayout", subTabBar)
            subTabLayout.FillDirection = Enum.FillDirection.Horizontal
            subTabLayout.SortOrder = Enum.SortOrder.LayoutOrder
            subTabLayout.Padding = UDim.new(0, 4)
            local subTabPages = Instance.new("Frame", tabboxBox)
            subTabPages.Name = "SubTabPages"
            subTabPages.Size = UDim2.new(1, 0, 0, 0)
            subTabPages.AutomaticSize = Enum.AutomaticSize.Y
            subTabPages.BackgroundTransparency = 1
            subTabPages.LayoutOrder = 2
            local subTabMethods = {}
            subTabMethods.SubTabs = {}
            subTabMethods.CurrentSubTab = nil
            function subTabMethods:AddTab(subTabName)
                local subTabBtn = Instance.new("TextButton", subTabBar)
                subTabBtn.Name = subTabName .. "Btn"
                subTabBtn.Size = UDim2.new(0, 0, 0, 24)
                subTabBtn.AutomaticSize = Enum.AutomaticSize.X
                subTabBtn.BackgroundColor3 = winState.currentTheme.ButtonBG
                subTabBtn.BackgroundTransparency = winState.bgTrans
                subTabBtn.Text = subTabName
                subTabBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
                subTabBtn.Font = Enum.Font.GothamMedium
                subTabBtn.TextSize = 11
                Instance.new("UICorner", subTabBtn).CornerRadius = UDim.new(0, 4)
                local btnPadding = Instance.new("UIPadding", subTabBtn)
                btnPadding.PaddingLeft = UDim.new(0, 8)
                btnPadding.PaddingRight = UDim.new(0, 8)
                local btnStroke = winState.createStroke(subTabBtn)
                btnStroke.Color = winState.currentTheme.Stroke
                btnStroke.Thickness = 1
                local subPage = Instance.new("Frame", subTabPages)
                subPage.Name = subTabName .. "Page"
                subPage.Size = UDim2.new(1, 0, 0, 0)
                subPage.AutomaticSize = Enum.AutomaticSize.Y
                subPage.BackgroundTransparency = 1
                subPage.Visible = false
                local subPagePad = Instance.new("UIPadding", subPage)
                subPagePad.PaddingLeft = UDim.new(0, 6)
                subPagePad.PaddingRight = UDim.new(0, 6)
                subPagePad.PaddingBottom = UDim.new(0, 6)
                local subPageLayout = Instance.new("UIListLayout", subPage)
                subPageLayout.SortOrder = Enum.SortOrder.LayoutOrder
                subPageLayout.Padding = UDim.new(0, 6)
                subTabBtn.MouseButton1Click:Connect(function()
                    for _, tabData in ipairs(subTabMethods.SubTabs) do
                        tabData.Button.BackgroundColor3 = winState.currentTheme.ButtonBG
                        tabData.Button.TextColor3 = Color3.fromRGB(180, 180, 180)
                        tabData.Page.Visible = false
                    end

                    subTabBtn.BackgroundColor3 = winState.currentTheme.Accent
                    subTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    subPage.Visible = true
                    subTabMethods.CurrentSubTab = subPage
                end)

                if #subTabMethods.SubTabs == 0 then
                    subTabBtn.BackgroundColor3 = winState.currentTheme.Accent
                    subTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    subPage.Visible = true
                    subTabMethods.CurrentSubTab = subPage
                end

                local tabData = {Button = subTabBtn, Page = subPage}
                table.insert(subTabMethods.SubTabs, tabData)
                return winState.makeElementMethods(subPage)
            end

            return subTabMethods
        end

        function methods:AddDivider(title)
            local holder = Instance.new("Frame", containerFrame)
            holder.BackgroundTransparency = 1
            holder.Size = UDim2.new(1, 0, 0, 16)
            if not title then
                local line = Instance.new("Frame", holder)
                line.Size = UDim2.new(1, 0, 0, 3)
                line.Position = UDim2.new(0, 0, 0.5, -1)
                line.BackgroundColor3 = winState.currentTheme.Stroke
                line.BorderSizePixel = 0
                line.Visible = true
                Instance.new("UICorner", line).CornerRadius = UDim.new(1, 0)
                local gradient = Instance.new("UIGradient", line)
                gradient.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.55),
                    NumberSequenceKeypoint.new(0.5, 0),
                    NumberSequenceKeypoint.new(1, 0.55)
                })

                return
            end

            local layout = Instance.new("UIListLayout", holder)
            layout.FillDirection = Enum.FillDirection.Horizontal
            layout.SortOrder = Enum.SortOrder.LayoutOrder
            layout.VerticalAlignment = Enum.VerticalAlignment.Center
            layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
            layout.Padding = UDim.new(0, 6)
            local leftLine = Instance.new("Frame", holder)
            leftLine.Size = UDim2.new(0, 0, 0, 3)
            leftLine.BackgroundColor3 = winState.currentTheme.Stroke
            leftLine.BorderSizePixel = 0
            leftLine.LayoutOrder = 1
            leftLine.Visible = true
            Instance.new("UICorner", leftLine).CornerRadius = UDim.new(1, 0)
            local leftFlex = Instance.new("UIFlexItem", leftLine)
            leftFlex.FlexMode = Enum.UIFlexMode.Fill
            local leftGradient = Instance.new("UIGradient", leftLine)
            leftGradient.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.55),
                NumberSequenceKeypoint.new(1, 0)
            })

            local label = Instance.new("TextLabel", holder)
            label.Size = UDim2.new(0, 0, 0, 14)
            label.AutomaticSize = Enum.AutomaticSize.X
            label.BackgroundTransparency = 1
            label.Text = title
            label.TextColor3 = Color3.fromRGB(160, 160, 160)
            label.Font = Enum.Font.GothamBold
            label.TextSize = 10
            label.TextXAlignment = Enum.TextXAlignment.Center
            label.LayoutOrder = 2
            local rightLine = Instance.new("Frame", holder)
            rightLine.Size = UDim2.new(0, 0, 0, 3)
            rightLine.BackgroundColor3 = winState.currentTheme.Stroke
            rightLine.BorderSizePixel = 0
            rightLine.LayoutOrder = 3
            rightLine.Visible = true
            Instance.new("UICorner", rightLine).CornerRadius = UDim.new(1, 0)
            local rightFlex = Instance.new("UIFlexItem", rightLine)
            rightFlex.FlexMode = Enum.UIFlexMode.Fill
            local rightGradient = Instance.new("UIGradient", rightLine)
        rightGradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 0.55)
        })
    end

    function window:AddTitle(tOptions)
        tOptions = tOptions or {}
        local text = type(tOptions) == "string" and tOptions or tOptions.Title or tOptions.title or tOptions.Text or tOptions.text or "Title"
        local titleSize = tOptions.Size or tOptions.size or 9
        local holder = Instance.new("Frame", winState.SidebarScroll)
        holder.Name = "Title"
        holder.Size = UDim2.new(1, 0, 0, 0)
        holder.AutomaticSize = Enum.AutomaticSize.Y
        holder.BackgroundTransparency = 1
        local pad = Instance.new("UIPadding", holder)
        pad.PaddingLeft = UDim.new(0, 6)
        pad.PaddingRight = UDim.new(0, 6)
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 4)
        local label = Instance.new("TextLabel", holder)
        label.Size = UDim2.new(1, 0, 0, 0)
        label.AutomaticSize = Enum.AutomaticSize.Y
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.Font = Enum.Font.GothamBold
        label.TextSize = titleSize
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextWrapped = true
        return holder
    end

        function methods:Addbutton(btnOptions)
            btnOptions = btnOptions or {}
            local title = btnOptions.title or "Button"
            local desc = btnOptions.desc or ""
            local callback = btnOptions.callback or function() end
            local btnFrame = Instance.new("Frame", containerFrame)
            btnFrame.Size = UDim2.new(1, 0, 0, 36)
            btnFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
            btnFrame.BackgroundTransparency = winState.bgTrans
            Instance.new("UICorner", btnFrame).CornerRadius = UDim.new(0, 6)
            local bStroke = winState.createStroke(btnFrame)
            bStroke.Color = winState.currentTheme.Stroke
            bStroke.Thickness = 1
            local textLabel = Instance.new("TextLabel", btnFrame)
            textLabel.Size = UDim2.new(0.7, 0, 1, 0)
            textLabel.Position = UDim2.new(0, 8, 0, 0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = title .. (desc ~= "" and " \n<font color='rgb(150,150,150)'>"..desc.."</font>" or "")
            textLabel.RichText = true
            textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            textLabel.Font = Enum.Font.GothamMedium
            textLabel.TextSize = 12
            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            local icon = Instance.new("ImageLabel", btnFrame)
            icon.Name = "ButtonIcon"
            icon.Size = UDim2.new(0, 16, 0, 16)
            icon.Position = UDim2.new(1, -24, 0.5, -8)
            icon.BackgroundTransparency = 1
            icon.Image = "rbxassetid://10734898355"
            icon.ImageColor3 = winState.currentTheme.IconCl
            local clickBtn = Instance.new("TextButton", btnFrame)
            clickBtn.Size = UDim2.new(1, 0, 1, 0)
            clickBtn.BackgroundTransparency = 1
            clickBtn.Text = ""
            clickBtn.MouseButton1Click:Connect(function()
                local oldColor = btnFrame.BackgroundColor3
                btnFrame.BackgroundColor3 = winState.currentTheme.Accent
                task.delay(0.1, function() btnFrame.BackgroundColor3 = oldColor end)
                callback()
            end)
        end

        function methods:Addtoggle(tglOptions)
            tglOptions = tglOptions or {}
            local title = tglOptions.title or "Toggle"
            local desc = tglOptions.desc or ""
            local flag = tglOptions.flag or tglOptions.Flag or title
            local defaultState = tglOptions.value
            if defaultState == nil then defaultState = tglOptions.default end
            if defaultState == nil then defaultState = false end
            if library.Flags[flag] ~= nil then defaultState = library.Flags[flag] end
            if flag then library.Flags[flag] = defaultState end
            local state = defaultState
            local callback = tglOptions.callback or function() end
            local tglFrame = Instance.new("Frame", containerFrame)
            tglFrame.Size = UDim2.new(1, 0, 0, 36)
            tglFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
            tglFrame.BackgroundTransparency = winState.bgTrans
            Instance.new("UICorner", tglFrame).CornerRadius = UDim.new(0, 6)
            local tStroke = winState.createStroke(tglFrame)
            tStroke.Color = winState.currentTheme.Stroke
            tStroke.Thickness = 1
            local textLabel = Instance.new("TextLabel", tglFrame)
            textLabel.Size = UDim2.new(0.7, 0, 1, 0)
            textLabel.Position = UDim2.new(0, 8, 0, 0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = title .. (desc ~= "" and " \n<font color='rgb(150,150,150)'>"..desc.."</font>" or "")
            textLabel.RichText = true
            textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            textLabel.Font = Enum.Font.GothamMedium
            textLabel.TextSize = 12
            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            local switch = Instance.new("Frame", tglFrame)
            switch.Size = UDim2.new(0, 34, 0, 18)
            switch.Position = UDim2.new(1, -42, 0.5, -9)
            switch.BackgroundColor3 = state and winState.currentTheme.Accent or Color3.fromRGB(50, 50, 55)
            Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
            local dot = Instance.new("Frame", switch)
            dot.Size = UDim2.new(0, 14, 0, 14)
            dot.Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
            dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
            local clickBtn = Instance.new("TextButton", tglFrame)
            clickBtn.Size = UDim2.new(1, 0, 1, 0)
            clickBtn.BackgroundTransparency = 1
            clickBtn.Text = ""
            local function updateToggle()
                core.TweenService:Create(switch, TweenInfo.new(0.2), {BackgroundColor3 = state and winState.currentTheme.Accent or Color3.fromRGB(50, 50, 55)}):Play()
                core.TweenService:Create(dot, TweenInfo.new(0.2), {Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)}):Play()
                core.onFlagChanged(flag, state)
                callback(state)
            end

            clickBtn.MouseButton1Click:Connect(function()
                state = not state
                updateToggle()
            end)

            library._flagApplies[flag] = function(newVal)
                state = newVal and true or false
                updateToggle()
            end

            if library._loadedFlags[flag] then updateToggle() end
            local toggleObj = {}
            function toggleObj:SetValue(newVal)
                state = newVal and true or false
                updateToggle()
            end

            function toggleObj:GetValue()
                return state
            end

            toggleObj.Frame = tglFrame
            return toggleObj
        end

        function methods:AddDropdown(ddOptions)
            ddOptions = ddOptions or {}
            local title = ddOptions.Title or "Dropdown"
            local desc = ddOptions.Desc or ""
            local list = ddOptions.Values or ddOptions.values or {}
            local flag = ddOptions.flag or ddOptions.Flag or title
            local selected = ddOptions.Value or ddOptions.value or {}
            if library.Flags[flag] ~= nil then
                if type(library.Flags[flag]) == "table" then selected = library.Flags[flag] else selected = {library.Flags[flag]} end
            else
                if flag and #selected>0 then library.Flags[flag] = selected end
            end

            local isMulti = ddOptions.Multi or false
            local search = ddOptions.Search or false
            local callback = ddOptions.Callback or function() end
            local function lightenColor(c, amt)
                return Color3.new(math.clamp(c.R + amt, 0, 1), math.clamp(c.G + amt, 0, 1), math.clamp(c.B + amt, 0, 1))
            end

            local ddFrame = Instance.new("Frame", containerFrame)
            ddFrame.Size = UDim2.new(1, 0, 0, 36)
            ddFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
            ddFrame.BackgroundTransparency = winState.bgTrans
            ddFrame.ClipsDescendants = true
            Instance.new("UICorner", ddFrame).CornerRadius = UDim.new(0, 6)
            local dStroke = winState.createStroke(ddFrame)
            dStroke.Color = winState.currentTheme.Stroke
            dStroke.Thickness = 1
            local function updateDropdownSearchText()
                local parts = {title, desc}
                if type(list) == "table" then
                    for _, value in ipairs(list) do table.insert(parts, tostring(value)) end
                end

                winState.searchExtraText[ddFrame] = table.concat(parts, " ")
            end

            updateDropdownSearchText()
            local top = Instance.new("TextButton", ddFrame)
            top.Size = UDim2.new(1, 0, 0, 36)
            top.BackgroundTransparency = 1
            top.Text = ""
            local textLabel = Instance.new("TextLabel", top)
            textLabel.Size = UDim2.new(0.6, 0, 1, 0)
            textLabel.Position = UDim2.new(0, 8, 0, 0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = title .. (desc ~= "" and " \n<font color='rgb(150,150,150)'>"..desc.."</font>" or "")
            textLabel.RichText = true
            textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            textLabel.Font = Enum.Font.GothamMedium
            textLabel.TextSize = 12
            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            local choiceText = Instance.new("TextLabel", top)
            choiceText.Size = UDim2.new(0.35, 0, 1, 0)
            choiceText.Position = UDim2.new(0.65, -20, 0, 0)
            choiceText.BackgroundTransparency = 1
            choiceText.Text = table.concat(selected, ", ")
            choiceText.TextColor3 = winState.currentTheme.Accent
            choiceText.Font = Enum.Font.Gotham
            choiceText.TextSize = 11
            choiceText.TextXAlignment = Enum.TextXAlignment.Right
            local arrow = Instance.new("TextLabel", top)
            arrow.Size = UDim2.new(0, 20, 1, 0)
            arrow.Position = UDim2.new(1, -20, 0, 0)
            arrow.BackgroundTransparency = 1
            arrow.Text = "v"
            arrow.TextColor3 = Color3.fromRGB(150, 150, 150)
            arrow.Font = Enum.Font.GothamBold
            arrow.TextSize = 12
            local expanded = false
            local optionButtons = {}
            local panelHeight = math.clamp((search and 36 or 0) + (#list * 32) + 12, 80, 240)
            local panelFinalPos = UDim2.new(1, -210, 0.5, -panelHeight / 2)
            local panelStartPos = UDim2.new(1, 10, 0.5, -panelHeight / 2)
            local dimBtn = Instance.new("TextButton", winState.MainUI)
            dimBtn.Name = title .. "DropdownDim"
            dimBtn.Size = UDim2.new(1, 0, 1, 0)
            dimBtn.Position = UDim2.new(0, 0, 0, 0)
            dimBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            dimBtn.BackgroundTransparency = 1
            dimBtn.BorderSizePixel = 0
            dimBtn.Visible = false
            dimBtn.ZIndex = 40
            dimBtn.Text = ""
            dimBtn.AutoButtonColor = false
            local panel = Instance.new("CanvasGroup", winState.MainUI)
            panel.Name = title .. "DropdownPanel"
            panel.Size = UDim2.new(0, 200, 0, panelHeight)
            panel.Position = panelStartPos
            panel.BackgroundColor3 = winState.currentTheme.SectionBG
            panel.BackgroundTransparency = winState.bgTrans
            panel.BorderSizePixel = 0
            panel.ClipsDescendants = true
            panel.Visible = false
            panel.ZIndex = 50
            panel.GroupTransparency = 1
            Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
            local panelStroke = winState.createStroke(panel)
            panelStroke.Color = winState.currentTheme.Stroke
            panelStroke.Thickness = 1
            local searchContainer
            local searchBox
            if search then
                searchContainer = Instance.new("Frame", panel)
                searchContainer.Size = UDim2.new(1, 0, 0, 34)
                searchContainer.Position = UDim2.new(0, 0, 0, 0)
                searchContainer.BackgroundTransparency = 1
                searchContainer.ZIndex = 51
                local searchPad = Instance.new("UIPadding", searchContainer)
                searchPad.PaddingLeft = UDim.new(0, 8)
                searchPad.PaddingRight = UDim.new(0, 8)
                searchPad.PaddingTop = UDim.new(0, 6)
                searchPad.PaddingBottom = UDim.new(0, 4)
                searchBox = Instance.new("TextBox", searchContainer)
                searchBox.Size = UDim2.new(1, 0, 1, 0)
                searchBox.BackgroundColor3 = winState.currentTheme.ButtonBG
                searchBox.BackgroundTransparency = winState.bgTrans
                searchBox.Text = ""
                searchBox.PlaceholderText = "search.."
                searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
                searchBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 120)
                searchBox.Font = Enum.Font.Gotham
                searchBox.TextSize = 12
                searchBox.ZIndex = 51
                searchBox.ClipsDescendants = true
                Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 4)
                local sBStroke = winState.createStroke(searchBox)
                sBStroke.Color = winState.currentTheme.Stroke
                sBStroke.Thickness = 1
                local searchSeparator = Instance.new("Frame", panel)
                searchSeparator.Name = "SearchSeparator"
                searchSeparator.Size = UDim2.new(1, -12, 0, 1)
                searchSeparator.Position = UDim2.new(0, 6, 0, 34)
                searchSeparator.BackgroundColor3 = winState.currentTheme.Stroke
                searchSeparator.BorderSizePixel = 0
                searchSeparator.ZIndex = 51
                searchSeparator.Visible = true
            end

            local optionsScroll = Instance.new("ScrollingFrame", panel)
            if search then
                optionsScroll.Size = UDim2.new(1, 0, 1, -36)
                optionsScroll.Position = UDim2.new(0, 0, 0, 36)
            else
                optionsScroll.Size = UDim2.new(1, 0, 1, 0)
                optionsScroll.Position = UDim2.new(0, 0, 0, 0)
            end

            optionsScroll.BackgroundTransparency = 1
            optionsScroll.BorderSizePixel = 0
            optionsScroll.ScrollBarThickness = 4
            optionsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
            optionsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
            optionsScroll.ScrollingDirection = Enum.ScrollingDirection.Y
            optionsScroll.ClipsDescendants = true
            optionsScroll.ZIndex = 51
            local scrollPad = Instance.new("UIPadding", optionsScroll)
            scrollPad.PaddingLeft = UDim.new(0, 6)
            scrollPad.PaddingRight = UDim.new(0, 6)
            scrollPad.PaddingTop = UDim.new(0, 6)
            scrollPad.PaddingBottom = UDim.new(0, 6)
            local scrollLayout = Instance.new("UIListLayout", optionsScroll)
            scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
            scrollLayout.Padding = UDim.new(0, 4)
            local function refreshSelected()
                choiceText.Text = table.concat(selected, ", ")
                if flag then
                    if isMulti then core.onFlagChanged(flag, selected) else core.onFlagChanged(flag, selected[1] or "") end
                end

                if isMulti then callback(selected) else callback(selected[1] or "") end
            end

            local function refreshOptionVisuals()
                for _, item in ipairs(optionButtons) do
                    local isSelected = table.find(selected, item.Value) ~= nil
                    item.Button.BackgroundColor3 = isSelected and lightenColor(winState.currentTheme.ButtonBG, 0.12) or winState.currentTheme.ButtonBG
                    item.Button.TextColor3 = isSelected and winState.currentTheme.Accent or Color3.fromRGB(200, 200, 200)
                    item.Indicator.Visible = isSelected
                end
            end

            local function closePanel()
                if not expanded then return end
                expanded = false
                arrow.Text = "v"
                if winState.currentOpenDropdown == closePanel then winState.currentOpenDropdown = nil end
                core.TweenService:Create(dimBtn, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1}):Play()
                core.TweenService:Create(panel, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = panelStartPos}):Play()
                winState.tweenFade(panel, 0, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In))
                task.delay(0.26, function()
                    if not expanded then
                        panel.Visible = false
                        dimBtn.Visible = false
                    end
                end)
            end

            local rebuildOptions
            local function openPanel()
                if rebuildOptions then rebuildOptions() end
                if winState.currentOpenDropdown and winState.currentOpenDropdown ~= closePanel then winState.currentOpenDropdown() end
                expanded = true
                dimBtn.Visible = true
                dimBtn.BackgroundTransparency = 1
                panel.Visible = true
                panel.Position = panelStartPos
                winState.applyFade(panel, 0, false)
                arrow.Text = "^"
                winState.currentOpenDropdown = closePanel
                core.TweenService:Create(dimBtn, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0.75}):Play()
                core.TweenService:Create(panel, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = panelFinalPos}):Play()
                winState.tweenFade(panel, 1, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
            end

            local pressStartTime = 0
            local pressStartPos = Vector2.new(0, 0)
            dimBtn.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    pressStartTime = tick()
                    pressStartPos = input.Position
                end
            end)

            dimBtn.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    local dt = tick() - pressStartTime
                    local dist = (input.Position - pressStartPos).Magnitude
                    if dt < 0.35 and dist < 12 then
                        closePanel()
                    end
                end
            end)

            rebuildOptions = function()
                if type(list) ~= "table" then list = list == nil and {} or {list} end
                if type(selected) ~= "table" then selected = selected == nil and {} or {selected} end
                for _, item in ipairs(optionButtons) do
                    item.Button:Destroy()
                end

                optionButtons = {}
                panelHeight = math.clamp((search and 36 or 0) + (#list * 32) + 12, 80, 240)
                panelFinalPos = UDim2.new(1, -210, 0.5, -panelHeight / 2)
                panelStartPos = UDim2.new(1, 10, 0.5, -panelHeight / 2)
                if expanded then
                    core.TweenService:Create(panel, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(0, 200, 0, panelHeight), Position = panelFinalPos}):Play()
                else
                    panel.Size = UDim2.new(0, 200, 0, panelHeight)
                    panel.Position = panelStartPos
                end

                for i, val in ipairs(list) do
                    local isSel = table.find(selected, val) ~= nil
                    local opt = Instance.new("TextButton", optionsScroll)
                    opt.Size = UDim2.new(1, 0, 0, 28)
                    opt.BackgroundColor3 = isSel and lightenColor(winState.currentTheme.ButtonBG, 0.12) or winState.currentTheme.ButtonBG
                    opt.BackgroundTransparency = winState.bgTrans
                    opt.Text = "     " .. val
                    opt.TextColor3 = isSel and winState.currentTheme.Accent or Color3.fromRGB(200, 200, 200)
                    opt.Font = Enum.Font.Gotham
                    opt.TextSize = 12
                    opt.TextXAlignment = Enum.TextXAlignment.Left
                    opt.BorderSizePixel = 0
                    opt.LayoutOrder = i
                    opt.ZIndex = 52
                    Instance.new("UICorner", opt).CornerRadius = UDim.new(0, 4)
                    local indicator = Instance.new("Frame", opt)
                    indicator.Name = "SelectedLine"
                    indicator.Size = UDim2.new(0, 3, 0, 20)
                    indicator.Position = UDim2.new(0, 0, 0.5, -10)
                    indicator.BackgroundColor3 = winState.currentTheme.Accent
                    indicator.BorderSizePixel = 0
                    indicator.Visible = isSel
                    indicator.ZIndex = 53
                    Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)
                    table.insert(optionButtons, {Button = opt, Value = val, Indicator = indicator})
                    opt.MouseButton1Click:Connect(function()
                        if isMulti then
                            local found = table.find(selected, val)
                            if found then
                                table.remove(selected, found)
                            else
                                table.insert(selected, val)
                            end
                        else
                            selected = {val}
                            closePanel()
                        end

                        refreshOptionVisuals()
                        refreshSelected()
                    end)
                end

                if search and searchBox and searchBox.Text ~= "" then
                    local searchText = searchBox.Text:lower()
                    for _, item in ipairs(optionButtons) do
                        item.Button.Visible = tostring(item.Value):lower():find(searchText, 1, true) ~= nil
                    end
                end
            end

            rebuildOptions()
            if search and searchBox then
                searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                    local searchText = searchBox.Text:lower()
                    for _, item in ipairs(optionButtons) do
                        if searchText == "" or tostring(item.Value):lower():find(searchText, 1, true) then
                            item.Button.Visible = true
                        else
                            item.Button.Visible = false
                        end
                    end
                end)
            end

            library._flagApplies[flag] = function(newVal)
                if type(newVal) == "table" then selected = newVal else selected = {newVal} end
                refreshOptionVisuals()
                refreshSelected()
            end

            if library._loadedFlags[flag] then refreshSelected() end
            top.MouseButton1Click:Connect(function()
                if expanded then closePanel() else openPanel() end
            end)

            local dropdownObj = {}
            function dropdownObj:SetValue(newVal)
                if type(newVal) == "table" then
                    selected = newVal
                else
                    selected = {newVal}
                end

                refreshOptionVisuals()
                refreshSelected()
            end

            function dropdownObj:GetValue()
                if isMulti then return selected else return selected[1] or "" end
            end

            function dropdownObj:SetValues(newValues, ...)
                local values = newValues
                if select("#", ...) > 0 then values = {newValues, ...} end
                if type(values) ~= "table" then values = values == nil and {} or {values} end
                list = values
                updateDropdownSearchText()
                if type(selected) ~= "table" then selected = selected == nil and {} or {selected} end
                local kept = {}
                for _, val in ipairs(selected) do
                    if table.find(list, val) ~= nil then table.insert(kept, val) end
                end

                local selectedChanged = #kept ~= #selected
                selected = kept
                rebuildOptions()
                if selectedChanged then refreshSelected() else choiceText.Text = table.concat(selected, ", ") end
                return self
            end

            function dropdownObj:GetValues()
                return list
            end

            dropdownObj.setvalues = dropdownObj.SetValues
            dropdownObj.getvalues = dropdownObj.GetValues
            setmetatable(dropdownObj, {
                __index = function(_, key)
                    if key == "Values" or key == "values" then return list end
                end,

                __newindex = function(obj, key, value)
                    if key == "Values" or key == "values" then obj:SetValues(value) else rawset(obj, key, value) end
                end
            })

            dropdownObj.Frame = ddFrame
            return dropdownObj
        end

        function methods:AddSlider(sldOptions)
            sldOptions = sldOptions or {}
            local title = sldOptions.Title or "Slider"
            local desc = sldOptions.Desc or ""
            local step = sldOptions.Step or 1
            local min = sldOptions.Value and sldOptions.Value.Min or sldOptions.Min or 0
            local max = sldOptions.Value and sldOptions.Value.Max or sldOptions.Max or 100
            local default = sldOptions.Value and sldOptions.Value.Default or sldOptions.Default or sldOptions.default or min
            local flag = sldOptions.flag or sldOptions.Flag or title
            if library.Flags[flag] ~= nil then default = library.Flags[flag] end
            default = math.clamp(math.round(default / step) * step, min, max)
            if flag then library.Flags[flag] = default end
            local callback = sldOptions.Callback or function() end
            local currentVal = default
            local sldFrame = Instance.new("Frame", containerFrame)
            sldFrame.Size = UDim2.new(1, 0, 0, 44)
            sldFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
            sldFrame.BackgroundTransparency = winState.bgTrans
            Instance.new("UICorner", sldFrame).CornerRadius = UDim.new(0, 6)
            local sStroke = winState.createStroke(sldFrame)
            sStroke.Color = winState.currentTheme.Stroke
            sStroke.Thickness = 1
            local textLabel = Instance.new("TextLabel", sldFrame)
            textLabel.Size = UDim2.new(0.6, 0, 0, 24)
            textLabel.Position = UDim2.new(0, 8, 0, 2)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = title .. (desc ~= "" and " <font color='rgb(150,150,150)'>- "..desc.."</font>" or "")
            textLabel.RichText = true
            textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            textLabel.Font = Enum.Font.GothamMedium
            textLabel.TextSize = 12
            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            local valLabel = Instance.new("TextBox", sldFrame)
            valLabel.Size = UDim2.new(0.35, 0, 0, 24)
            valLabel.Position = UDim2.new(0.65, -8, 0, 2)
            valLabel.BackgroundTransparency = 1
            valLabel.Text = tostring(default)
            valLabel.TextColor3 = winState.currentTheme.Accent
            valLabel.Font = Enum.Font.GothamBold
            valLabel.TextSize = 12
            valLabel.TextXAlignment = Enum.TextXAlignment.Right
            valLabel.ClearTextOnFocus = false
            local lane = Instance.new("Frame", sldFrame)
            lane.Name = "SliderLane"
            lane.Size = UDim2.new(1, -16, 0, 4)
            lane.Position = UDim2.new(0, 8, 1, -12)
            lane.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
            Instance.new("UICorner", lane)
            local fill = Instance.new("Frame", lane)
            fill.Name = "SliderFill"
            fill.Size = UDim2.new(math.clamp((default - min) / (max - min), 0, 1), 0, 1, 0)
            fill.BackgroundColor3 = winState.currentTheme.Accent
            Instance.new("UICorner", fill)
            local dot = Instance.new("Frame", lane)
            dot.Name = "SliderDot"
            dot.Size = UDim2.new(0, 12, 0, 12)
            dot.AnchorPoint = Vector2.new(0.5, 0.5)
            dot.Position = UDim2.new(math.clamp((default - min) / (max - min), 0, 1), 0, 0.5, 0)
            dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            dot.BorderSizePixel = 0
            dot.ZIndex = 3
            Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
            local dotStroke = winState.createStroke(dot)
            dotStroke.Color = winState.currentTheme.Accent
            dotStroke.Thickness = 2
            local sliderBtn = Instance.new("TextButton", lane)
            sliderBtn.Name = "SliderButton"
            sliderBtn.Size = UDim2.new(1, 0, 3, 0)
            sliderBtn.Position = UDim2.new(0, 0, -1, 0)
            sliderBtn.BackgroundTransparency = 1
            sliderBtn.Text = ""
            local sliding = false
            local fillTween = nil
            local dotTween = nil
            local function applyValue(newVal)
                local snappedVal = math.clamp(math.round(newVal / step) * step, min, max)
                local ratio = (snappedVal - min) / (max - min)
                local changed = snappedVal ~= currentVal
                currentVal = snappedVal
                valLabel.Text = tostring(currentVal)
                if changed then
                    if fillTween then fillTween:Cancel() end
                    if dotTween then dotTween:Cancel() end
                    fillTween = core.TweenService:Create(fill, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(ratio, 0, 1, 0)})
                    fillTween:Play()
                    dotTween = core.TweenService:Create(dot, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new(ratio, 0, 0.5, 0)})
                    dotTween:Play()
                else
                    fill.Size = UDim2.new(ratio, 0, 1, 0)
                    dot.Position = UDim2.new(ratio, 0, 0.5, 0)
                end

                core.onFlagChanged(flag, currentVal)
                callback(currentVal)
            end

            local function updateSlider(input)
                local currentX = input.Position.X
                local startX = lane.AbsolutePosition.X
                local width = lane.AbsoluteSize.X
                local ratio = math.clamp((currentX - startX) / width, 0, 1)
                local exactVal = min + (ratio * (max - min))
                applyValue(exactVal)
            end

            sliderBtn.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    sliding = true
                    updateSlider(input)
                end
            end)

            core.UIS.InputChanged:Connect(function(input)
                if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    updateSlider(input)
                end
            end)

            core.UIS.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    sliding = false
                end
            end)

            valLabel.FocusLost:Connect(function()
                local inputNum = tonumber(valLabel.Text)
                if inputNum then
                    applyValue(inputNum)
                else
                    valLabel.Text = tostring(currentVal)
                end
            end)

            library._flagApplies[flag] = function(newVal)
                applyValue(newVal)
            end

            callback(default)
            local sliderObj = {}
            function sliderObj:SetValue(newVal)
                applyValue(newVal)
            end

            function sliderObj:GetValue()
                return currentVal
            end

            sliderObj.Frame = sldFrame
            return sliderObj
        end

        function methods:AddParagraph(pOptions)
            pOptions = pOptions or {}
            local title = pOptions.Title or pOptions.title or "Paragraph"
            local desc = pOptions.Desc or pOptions.desc or ""
            local colorStr = pOptions.Color or pOptions.color or "White"
            local buttonData = pOptions.Button or pOptions.button or nil
            local buttonsData = pOptions.Buttons or pOptions.buttons or nil
            local colorMap = {
                white = Color3.fromRGB(255, 255, 255),
                gray = Color3.fromRGB(160, 160, 160),
                grey = Color3.fromRGB(160, 160, 160),
                red = Color3.fromRGB(255, 80, 80),
                blue = Color3.fromRGB(80, 140, 255),
                green = Color3.fromRGB(80, 200, 120),
                purple = Color3.fromRGB(160, 80, 255),
                pink = Color3.fromRGB(255, 105, 180)
            }

            local pFrame = Instance.new("Frame", containerFrame)
            pFrame.Name = "Paragraph"
            pFrame.Size = UDim2.new(1, 0, 0, 0)
            pFrame.AutomaticSize = Enum.AutomaticSize.Y
            pFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
            pFrame.BackgroundTransparency = winState.bgTrans
            Instance.new("UICorner", pFrame).CornerRadius = UDim.new(0, 6)
            local pStroke = winState.createStroke(pFrame)
            pStroke.Color = winState.currentTheme.Stroke
            pStroke.Thickness = 1
            local pPad = Instance.new("UIPadding", pFrame)
            pPad.PaddingLeft = UDim.new(0, 8)
            pPad.PaddingRight = UDim.new(0, 8)
            pPad.PaddingTop = UDim.new(0, 6)
            pPad.PaddingBottom = UDim.new(0, 6)
            local pLayout = Instance.new("UIListLayout", pFrame)
            pLayout.SortOrder = Enum.SortOrder.LayoutOrder
            pLayout.Padding = UDim.new(0, 4)
            local titleLabel = Instance.new("TextLabel", pFrame)
            titleLabel.Name = "Title"
            titleLabel.Size = UDim2.new(1, 0, 0, 16)
            titleLabel.BackgroundTransparency = 1
            titleLabel.Text = title
            local lowerColor = string.lower(tostring(colorStr))
            titleLabel.TextColor3 = colorMap[lowerColor] or Color3.fromRGB(255, 255, 255)
            titleLabel.Font = Enum.Font.GothamBold
            titleLabel.TextSize = 12
            titleLabel.TextXAlignment = Enum.TextXAlignment.Left
            local descLabel = Instance.new("TextLabel", pFrame)
            descLabel.Name = "Desc"
            descLabel.Size = UDim2.new(1, 0, 0, 0)
            descLabel.AutomaticSize = Enum.AutomaticSize.Y
            descLabel.BackgroundTransparency = 1
            descLabel.Text = desc
            descLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
            descLabel.Font = Enum.Font.Gotham
            descLabel.TextSize = 11
            descLabel.TextWrapped = true
            descLabel.TextXAlignment = Enum.TextXAlignment.Left
            local function createParaButton(bCfg, isInContainer)
                bCfg = bCfg or {}
                local bTitle = bCfg.title or bCfg.Title or "Button"
                local bCallback = bCfg.callback or bCfg.Callback or bCfg.fallback or function() end
                local parent = isInContainer or pFrame
                local bFrame = Instance.new("TextButton", parent)
                bFrame.Name = "ParaButton"
                if isInContainer then
                    bFrame.Size = UDim2.new(1/#isInContainer.Count, -6*(isInContainer.Count-1)/isInContainer.Count, 0, 28)
                else
                    bFrame.Size = UDim2.new(1, 0, 0, 28)
                end

                bFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
                bFrame.BackgroundTransparency = winState.bgTrans
                bFrame.Text = ""
                bFrame.AutoButtonColor = false
                bFrame.ClipsDescendants = false
                Instance.new("UICorner", bFrame).CornerRadius = UDim.new(0, 6)
                local bStroke = winState.createStroke(bFrame)
                bStroke.Color = winState.currentTheme.Stroke
                bStroke.Thickness = 2.5
                bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                local bLabel = Instance.new("TextLabel", bFrame)
                bLabel.Size = UDim2.new(1, -12, 1, 0)
                bLabel.Position = UDim2.new(0, 6, 0, 0)
                bLabel.BackgroundTransparency = 1
                bLabel.Text = bTitle
                bLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                bLabel.Font = Enum.Font.GothamMedium
                bLabel.TextSize = 11
                bLabel.TextXAlignment = Enum.TextXAlignment.Center
                bFrame.MouseButton1Click:Connect(function()
                    bFrame.BackgroundColor3 = winState.currentTheme.Accent
                    task.delay(0.1, function()
                        bFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
                    end)

                    bCallback()
                end)

                return bFrame
            end

            local function createDoubleTripleButtons(btnList)
                if #btnList == 0 then return end
                if #btnList > 3 then
                    local limited = {}
                    for i=1,3 do
                        table.insert(limited, btnList[i])
                    end

                    btnList = limited
                end

                local container = Instance.new("Frame", pFrame)
                container.Name = "ParaButtonsContainer"
                container.Size = UDim2.new(1, 0, 0, 28)
                container.BackgroundTransparency = 1
                container.ClipsDescendants = false
                local layout = Instance.new("UIListLayout", container)
                layout.FillDirection = Enum.FillDirection.Horizontal
                layout.SortOrder = Enum.SortOrder.LayoutOrder
                layout.Padding = UDim.new(0, 6)
                local count = #btnList
                for _, bCfg in ipairs(btnList) do
                    bCfg = bCfg or {}
                    local bTitle = bCfg.title or bCfg.Title or "Button"
                    local bCallback = bCfg.callback or bCfg.Callback or bCfg.fallback or function() end
                    local bFrame = Instance.new("TextButton", container)
                    bFrame.Name = "ParaButton"
                    bFrame.Size = UDim2.new(1/count, -6*(count-1)/count, 0, 28)
                    bFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
                    bFrame.BackgroundTransparency = winState.bgTrans
                    bFrame.Text = ""
                    bFrame.AutoButtonColor = false
                    bFrame.ClipsDescendants = false
                    Instance.new("UICorner", bFrame).CornerRadius = UDim.new(0, 6)
                    local bStroke = winState.createStroke(bFrame)
                    bStroke.Color = winState.currentTheme.Stroke
                    bStroke.Thickness = 2.5
                    bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                    local bLabel = Instance.new("TextLabel", bFrame)
                    bLabel.Size = UDim2.new(1, -6, 1, 0)
                    bLabel.Position = UDim2.new(0, 3, 0, 0)
                    bLabel.BackgroundTransparency = 1
                    bLabel.Text = bTitle
                    bLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                    bLabel.Font = Enum.Font.GothamMedium
                    bLabel.TextSize = 11
                    bLabel.TextXAlignment = Enum.TextXAlignment.Center
                    bFrame.MouseButton1Click:Connect(function()
                        bFrame.BackgroundColor3 = winState.currentTheme.Accent
                        task.delay(0.1, function()
                            bFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
                        end)

                        bCallback()
                    end)
                end
            end

            if buttonsData and type(buttonsData) == "table" and buttonsData[1] then
                createDoubleTripleButtons(buttonsData)
            elseif buttonData then
                createParaButton(buttonData, nil)
            end

            local paraObj = {}
            paraObj.Frame = pFrame
            function paraObj:SetDesc(newDesc)
                descLabel.Text = newDesc
            end

            function paraObj:SetTitle(newTitle)
                titleLabel.Text = newTitle
            end

            function paraObj:SetColor(newColor)
                local lc = string.lower(tostring(newColor))
                titleLabel.TextColor3 = colorMap[lc] or Color3.fromRGB(255,255,255)
            end

            function paraObj:AddButton(bCfg)
                return createParaButton(bCfg, nil)
            end

            function paraObj:button(bCfg)
                return createParaButton(bCfg, nil)
            end

            function paraObj:AddButtons(btnList)
                return createDoubleTripleButtons(btnList)
            end

            return paraObj
        end

        function methods:AddCode(cOptions)
            cOptions = cOptions or {}
            local isInGroup = false
            do
                local cur = containerFrame
                while cur do
                    if cur.Name == "GroupLeft" or cur.Name == "GroupRight" or cur.Name == "GroupRow" then
                        isInGroup = true
                        break
                    end

                    cur = cur.Parent
                end
            end

            local maxLines = isInGroup and 3 or 8
            local title = cOptions.title or cOptions.Title or ""
            local content = cOptions.content or cOptions.Content or cOptions.code or cOptions.Code or ""
            content = tostring(content)
            local showNum = cOptions.numline
            if showNum == nil then showNum = cOptions.Numline end
            if showNum == nil then showNum = cOptions.NumLine end
            if showNum == nil then showNum = true end
            local showCopy = cOptions.btncopy
            if showCopy == nil then showCopy = cOptions.Btncopy end
            if showCopy == nil then showCopy = cOptions.BtnCopy end
            if showCopy == nil then showCopy = cOptions.copy end
            if showCopy == nil then showCopy = true end
            local TextService = game:GetService("TextService")
            local function splitLines(text)
                local lines = {}
                if text == "" then
                    lines = {""}
                else
                    for line in (text .. "\n"):gmatch("(.-)\n") do
                        table.insert(lines, line)
                    end

                    if #lines == 0 then lines = {""} end
                end

                return lines
            end

            local function buildNumbers(lines)
                local nums = {}
                for i = 1, #lines do nums[i] = tostring(i) end
                return table.concat(nums, "\n")
            end

            local function measure(lines, text)
                local lineH = TextService:GetTextSize("A", 12, Enum.Font.Code, Vector2.new(1000, 1000)).Y
                if lineH <= 0 then lineH = 15 end
                local maxW = 0
                for _, line in ipairs(lines) do
                    local w = TextService:GetTextSize(line ~= "" and line or " ", 12, Enum.Font.Code, Vector2.new(10000, 1000)).X
                    if w > maxW then maxW = w end
                end

                local totalH = #lines * lineH
                local maxDigits = tostring(#lines):len()
                local numW = 0
                if showNum then
                    numW = maxDigits * 8 + 8
                    if numW < 20 then numW = 20 end
                end

                return maxW, totalH, lineH, numW
            end

            local codeFrame = Instance.new("Frame", containerFrame)
            codeFrame.Name = "Code"
            codeFrame.Size = UDim2.new(1, 0, 0, 0)
            codeFrame.AutomaticSize = Enum.AutomaticSize.Y
            codeFrame.BackgroundColor3 = winState.currentTheme.SectionBG
            codeFrame.BackgroundTransparency = winState.bgTrans
            codeFrame.BorderSizePixel = 0
            codeFrame.ClipsDescendants = true
            Instance.new("UICorner", codeFrame).CornerRadius = UDim.new(0, 6)
            local codeStroke = winState.createStroke(codeFrame)
            codeStroke.Color = winState.currentTheme.Stroke
            codeStroke.Thickness = 1
            local codeLayout = Instance.new("UIListLayout", codeFrame)
            codeLayout.SortOrder = Enum.SortOrder.LayoutOrder
            codeLayout.Padding = UDim.new(0, 0)
            local header = Instance.new("Frame", codeFrame)
            header.Name = "Header"
            header.Size = UDim2.new(1, 0, 0, 32)
            header.BackgroundTransparency = 1
            header.BorderSizePixel = 0
            header.LayoutOrder = 1
            local titleLabel = Instance.new("TextLabel", header)
            titleLabel.Name = "Title"
            titleLabel.Size = UDim2.new(1, -48, 1, 0)
            titleLabel.Position = UDim2.new(0, 10, 0, 0)
            titleLabel.BackgroundTransparency = 1
            titleLabel.Text = title
            titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            titleLabel.Font = Enum.Font.GothamBold
            titleLabel.TextSize = 12
            titleLabel.TextXAlignment = Enum.TextXAlignment.Left
            titleLabel.TextYAlignment = Enum.TextYAlignment.Center
            local copyBtn = Instance.new("TextButton", header)
            copyBtn.Name = "CopyBtn"
            copyBtn.Size = UDim2.new(0, 28, 0, 28)
            copyBtn.Position = UDim2.new(1, -38, 0.5, -14)
            copyBtn.BackgroundColor3 = winState.currentTheme.ButtonBG
            copyBtn.BackgroundTransparency = winState.bgTrans
            copyBtn.BorderSizePixel = 0
            copyBtn.Text = ""
            copyBtn.Visible = showCopy
            copyBtn.ZIndex = 2
            Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 6)
            local copyStroke = winState.createStroke(copyBtn)
            copyStroke.Color = winState.currentTheme.Stroke
            copyStroke.Thickness = 1
            local copyIcon = Instance.new("ImageLabel", copyBtn)
            copyIcon.Name = "CopyIcon"
            copyIcon.Size = UDim2.new(0, 16, 0, 16)
            copyIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            copyIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
            copyIcon.BackgroundTransparency = 1
            copyIcon.Image = core.resolveIcon("copy", "copy")
            copyIcon.ImageColor3 = winState.currentTheme.IconCl
            copyIcon.ZIndex = 3
            local divider = Instance.new("Frame", codeFrame)
            divider.Name = "Divider"
            divider.Size = UDim2.new(1, 0, 0, 1)
            divider.BackgroundColor3 = winState.currentTheme.Stroke
            divider.BorderSizePixel = 0
            divider.LayoutOrder = 2
            local lines0 = splitLines(content)
            local maxW0, totalH0, lineH0, numW0 = measure(lines0, content)
            local visibleH0 = math.min(totalH0, maxLines * lineH0)
            local body = Instance.new("Frame", codeFrame)
            body.Name = "Body"
            body.Size = UDim2.new(1, 0, 0, visibleH0 + 16)
            body.BackgroundTransparency = 1
            body.BorderSizePixel = 0
            body.ClipsDescendants = true
            body.LayoutOrder = 3
            local bodyPad = Instance.new("UIPadding", body)
            bodyPad.PaddingLeft = UDim.new(0, 10)
            bodyPad.PaddingRight = UDim.new(0, 10)
            bodyPad.PaddingTop = UDim.new(0, 8)
            bodyPad.PaddingBottom = UDim.new(0, 8)
            local numScroll = Instance.new("ScrollingFrame", body)
            numScroll.Name = "NumScroll"
            numScroll.Size = UDim2.new(0, numW0, 1, 0)
            numScroll.Position = UDim2.new(0, 0, 0, 0)
            numScroll.BackgroundTransparency = 1
            numScroll.BorderSizePixel = 0
            numScroll.ScrollBarThickness = 0
            numScroll.ScrollingDirection = Enum.ScrollingDirection.Y
            numScroll.CanvasSize = UDim2.new(0, numW0, 0, totalH0)
            numScroll.Visible = showNum
            local numLabel = Instance.new("TextLabel", numScroll)
            numLabel.Name = "NumLine"
            numLabel.Size = UDim2.new(0, numW0, 0, totalH0)
            numLabel.Position = UDim2.new(0, 0, 0, 0)
            numLabel.BackgroundTransparency = 1
            numLabel.Text = buildNumbers(lines0)
            numLabel.TextColor3 = Color3.fromRGB(120, 120, 120)
            numLabel.Font = Enum.Font.Code
            numLabel.TextSize = 12
            numLabel.TextXAlignment = Enum.TextXAlignment.Left
            numLabel.TextYAlignment = Enum.TextYAlignment.Top
            numLabel.TextWrapped = false
            local codeScroll = Instance.new("ScrollingFrame", body)
            codeScroll.Name = "CodeScroll"
            if showNum then
                codeScroll.Size = UDim2.new(1, -(numW0 + 8), 1, 0)
                codeScroll.Position = UDim2.new(0, numW0 + 8, 0, 0)
            else
                codeScroll.Size = UDim2.new(1, 0, 1, 0)
                codeScroll.Position = UDim2.new(0, 0, 0, 0)
            end

            codeScroll.BackgroundTransparency = 1
            codeScroll.BorderSizePixel = 0
            codeScroll.ScrollBarThickness = 4
            codeScroll.ScrollBarImageColor3 = winState.currentTheme.Stroke
            codeScroll.ScrollingDirection = Enum.ScrollingDirection.XY
            codeScroll.CanvasSize = UDim2.new(0, maxW0, 0, totalH0)
            local codeLabel = Instance.new("TextLabel", codeScroll)
            codeLabel.Name = "Content"
            codeLabel.Size = UDim2.new(0, maxW0, 0, totalH0)
            codeLabel.Position = UDim2.new(0, 0, 0, 0)
            codeLabel.BackgroundTransparency = 1
            codeLabel.Text = content
            codeLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            codeLabel.Font = Enum.Font.Code
            codeLabel.TextSize = 12
            codeLabel.TextXAlignment = Enum.TextXAlignment.Left
            codeLabel.TextYAlignment = Enum.TextYAlignment.Top
            codeLabel.TextWrapped = false
            local syncing = false
            codeScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                if syncing then return end
                syncing = true
                numScroll.CanvasPosition = Vector2.new(0, codeScroll.CanvasPosition.Y)
                syncing = false
            end)

            numScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                if syncing then return end
                syncing = true
                codeScroll.CanvasPosition = Vector2.new(codeScroll.CanvasPosition.X, numScroll.CanvasPosition.Y)
                syncing = false
            end)

            local function refresh(newContent)
                content = tostring(newContent or "")
                local lines = splitLines(content)
                local maxW, totalH, lineH, numW = measure(lines, content)
                local visibleH = math.min(totalH, maxLines * lineH)
                body.Size = UDim2.new(1, 0, 0, visibleH + 16)
                numLabel.Text = buildNumbers(lines)
                numLabel.Size = UDim2.new(0, numW, 0, totalH)
                numScroll.Size = UDim2.new(0, numW, 1, 0)
                numScroll.CanvasSize = UDim2.new(0, numW, 0, totalH)
                codeLabel.Text = content
                codeLabel.Size = UDim2.new(0, maxW, 0, totalH)
                codeScroll.CanvasSize = UDim2.new(0, maxW, 0, totalH)
                if showNum then
                    codeScroll.Size = UDim2.new(1, -(numW + 8), 1, 0)
                    codeScroll.Position = UDim2.new(0, numW + 8, 0, 0)
                else
                    codeScroll.Size = UDim2.new(1, 0, 1, 0)
                    codeScroll.Position = UDim2.new(0, 0, 0, 0)
                end

                codeScroll.CanvasPosition = Vector2.new(0, 0)
                numScroll.CanvasPosition = Vector2.new(0, 0)
            end

            copyBtn.MouseButton1Click:Connect(function()
                if typeof(setclipboard) == "function" then
                    pcall(setclipboard, content)
                elseif typeof(toclipboard) == "function" then
                    pcall(toclipboard, content)
                end

                local oldBg = copyBtn.BackgroundColor3
                copyBtn.BackgroundColor3 = winState.currentTheme.Accent
                copyIcon.Image = core.resolveIcon("copy-check", "copy-check")
                task.delay(0.8, function()
                    copyBtn.BackgroundColor3 = oldBg
                    copyIcon.Image = core.resolveIcon("copy", "copy")
                end)
            end)

            local codeObj = {}
            codeObj.Frame = codeFrame
            function codeObj:SetContent(newContent)
                refresh(newContent)
            end

            function codeObj:SetCode(newContent)
                codeObj:SetContent(newContent)
            end

            function codeObj:SetTitle(newTitle)
                titleLabel.Text = tostring(newTitle or "")
            end

            function codeObj:SetNumline(state)
                showNum = state and true or false
                numScroll.Visible = showNum
                refresh(content)
            end

            function codeObj:SetBtnCopy(state)
                showCopy = state and true or false
                copyBtn.Visible = showCopy
            end

            return codeObj
        end

        function methods:Addcode(cOptions)
            return methods:AddCode(cOptions)
        end

        function methods:AddKeybind(kbOptions)
            kbOptions = kbOptions or {}
            local title = kbOptions.title or kbOptions.Title or "Keybind"
            local desc = kbOptions.desc or kbOptions.Desc or ""
            local flag = kbOptions.flag or kbOptions.Flag or title
            local currentKey = kbOptions.Value or kbOptions.value or "G"
            if library.Flags[flag] ~= nil then currentKey = library.Flags[flag] end
            if flag then library.Flags[flag] = currentKey end
            local callback = kbOptions.Callback or kbOptions.callback or function() end
            local kbFrame = Instance.new("Frame", containerFrame)
            kbFrame.Size = UDim2.new(1, 0, 0, 36)
            kbFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
            kbFrame.BackgroundTransparency = winState.bgTrans
            Instance.new("UICorner", kbFrame).CornerRadius = UDim.new(0, 6)
            local kStroke = winState.createStroke(kbFrame)
            kStroke.Color = winState.currentTheme.Stroke
            kStroke.Thickness = 1
            local textLabel = Instance.new("TextLabel", kbFrame)
            textLabel.Size = UDim2.new(0.7, 0, 1, 0)
            textLabel.Position = UDim2.new(0, 8, 0, 0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = title .. (desc ~= "" and " \n<font color='rgb(150,150,150)'>"..desc.."</font>" or "")
            textLabel.RichText = true
            textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            textLabel.Font = Enum.Font.GothamMedium
            textLabel.TextSize = 12
            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            local bindBox = Instance.new("TextButton", kbFrame)
            bindBox.Size = UDim2.new(0, 45, 0, 20)
            bindBox.Position = UDim2.new(1, -53, 0.5, -10)
            bindBox.BackgroundColor3 = winState.currentTheme.SectionBG
            bindBox.BackgroundTransparency = winState.bgTrans
            bindBox.Text = currentKey
            bindBox.TextColor3 = winState.currentTheme.Accent
            bindBox.Font = Enum.Font.GothamBold
            bindBox.TextSize = 11
            Instance.new("UICorner", bindBox).CornerRadius = UDim.new(0, 4)
            local bStroke = winState.createStroke(bindBox)
            bStroke.Color = winState.currentTheme.Stroke
            bStroke.Thickness = 1
            local listen = false
            bindBox.MouseButton1Click:Connect(function()
                listen = true
                bindBox.Text = "..."
            end)

            core.UIS.InputBegan:Connect(function(input, processed)
                if listen and not processed then
                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        listen = false
                        currentKey = input.KeyCode.Name
                        bindBox.Text = currentKey
                        core.onFlagChanged(flag, currentKey)
                        callback(currentKey)
                    end
                end
            end)

            library._flagApplies[flag] = function(newVal)
                currentKey = tostring(newVal)
                bindBox.Text = currentKey
                core.onFlagChanged(flag, currentKey)
                callback(currentKey)
            end

            if library._loadedFlags[flag] then callback(currentKey) end
            local keybindObj = {}
            function keybindObj:SetValue(newVal)
                if typeof(newVal) == "EnumItem" then newVal = newVal.Name end
                currentKey = tostring(newVal)
                bindBox.Text = currentKey
                core.onFlagChanged(flag, currentKey)
                callback(currentKey)
            end

            function keybindObj:GetValue()
                return currentKey
            end

            keybindObj.Frame = kbFrame
            return keybindObj
        end

        function methods:AddInput(inpOptions)
            inpOptions = inpOptions or {}
            local title = inpOptions.Title or "Input"
            local desc = inpOptions.Desc or ""
            local flag = inpOptions.flag or inpOptions.Flag or title
            local default = inpOptions.Value or inpOptions.value or inpOptions.default or ""
            if library.Flags[flag] ~= nil then default = library.Flags[flag] end
            if flag then library.Flags[flag] = default end
            local callback = inpOptions.Callback or function() end
            local placeholderText = inpOptions.placeholder or inpOptions.Placeholder or inpOptions.PlaceholderText or "content"
            local inpFrame = Instance.new("Frame", containerFrame)
            inpFrame.Size = UDim2.new(1, 0, 0, 36)
            inpFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
            inpFrame.BackgroundTransparency = winState.bgTrans
            Instance.new("UICorner", inpFrame).CornerRadius = UDim.new(0, 6)
            local iStroke = winState.createStroke(inpFrame)
            iStroke.Color = winState.currentTheme.Stroke
            iStroke.Thickness = 1
            local textLabel = Instance.new("TextLabel", inpFrame)
            textLabel.Size = UDim2.new(0.5, 0, 1, 0)
            textLabel.Position = UDim2.new(0, 8, 0, 0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = title .. (desc ~= "" and " \n<font color='rgb(150,150,150)'>"..desc.."</font>" or "")
            textLabel.RichText = true
            textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            textLabel.Font = Enum.Font.GothamMedium
            textLabel.TextSize = 12
            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            local textBox = Instance.new("TextBox", inpFrame)
            textBox.Size = UDim2.new(0.45, 0, 0, 24)
            textBox.Position = UDim2.new(1, -8, 0.5, -12)
            textBox.AnchorPoint = Vector2.new(1, 0)
            textBox.BackgroundColor3 = winState.currentTheme.SectionBG
            textBox.BackgroundTransparency = winState.bgTrans
            textBox.Text = default
            textBox.TextColor3 = Color3.fromRGB(255, 255, 255)
            textBox.Font = Enum.Font.Gotham
            textBox.TextSize = 12
            textBox.PlaceholderText = placeholderText
            textBox.ClipsDescendants = true
            Instance.new("UICorner", textBox).CornerRadius = UDim.new(0, 4)
            local tStroke = winState.createStroke(textBox)
            tStroke.Color = winState.currentTheme.Stroke
            tStroke.Thickness = 1
            textBox.FocusLost:Connect(function()
                core.onFlagChanged(flag, textBox.Text)
                callback(textBox.Text)
            end)

            library._flagApplies[flag] = function(newVal)
                textBox.Text = tostring(newVal)
                core.onFlagChanged(flag, textBox.Text)
                callback(textBox.Text)
            end

            if library._loadedFlags[flag] then callback(default) end
            local inputObj = {}
            function inputObj:SetValue(newVal)
                textBox.Text = tostring(newVal or "")
                core.onFlagChanged(flag, textBox.Text)
                callback(textBox.Text)
            end

            function inputObj:GetValue()
                return textBox.Text
            end

            inputObj.Frame = inpFrame
            inputObj.TextBox = textBox
            return inputObj
        end

        function methods:AddColorpicker(cpOptions)
            cpOptions = cpOptions or {}
            local title = cpOptions.Title or "Colorpicker"
            local desc = cpOptions.Desc or ""
            local flag = cpOptions.flag or cpOptions.Flag or title
            local default = cpOptions.Default or cpOptions.default or Color3.fromRGB(255, 255, 255)
            if library.Flags[flag] ~= nil then
                local sv = library.Flags[flag]
                if type(sv) == "table" and sv.r then default = Color3.new(sv.r, sv.g, sv.b) elseif typeof(sv) == "Color3" then default = sv end
            else
                if flag then library.Flags[flag] = {r=default.R,g=default.G,b=default.B,__type="Color3"} end
            end

            local callback = cpOptions.Callback or function() end
            local currentR = math.round(default.R * 255)
            local currentG = math.round(default.G * 255)
            local currentB = math.round(default.B * 255)
            local cpFrame = Instance.new("Frame", containerFrame)
            cpFrame.Size = UDim2.new(1, 0, 0, 36)
            cpFrame.BackgroundColor3 = winState.currentTheme.ButtonBG
            cpFrame.BackgroundTransparency = winState.bgTrans
            cpFrame.ClipsDescendants = true
            Instance.new("UICorner", cpFrame).CornerRadius = UDim.new(0, 6)
            local cStroke = winState.createStroke(cpFrame)
            cStroke.Color = winState.currentTheme.Stroke
            cStroke.Thickness = 1
            local top = Instance.new("TextButton", cpFrame)
            top.Size = UDim2.new(1, 0, 0, 36)
            top.BackgroundTransparency = 1
            top.Text = ""
            local textLabel = Instance.new("TextLabel", top)
            textLabel.Size = UDim2.new(0.7, 0, 1, 0)
            textLabel.Position = UDim2.new(0, 8, 0, 0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = title .. (desc ~= "" and " \n<font color='rgb(150,150,150)'>"..desc.."</font>" or "")
            textLabel.RichText = true
            textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            textLabel.Font = Enum.Font.GothamMedium
            textLabel.TextSize = 12
            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            local box = Instance.new("Frame", top)
            box.Size = UDim2.new(0, 34, 0, 18)
            box.Position = UDim2.new(1, -42, 0.5, -9)
            box.BackgroundColor3 = default
            Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)
            local bStroke = winState.createStroke(box)
            bStroke.Color = winState.currentTheme.Stroke
            bStroke.Thickness = 1
            local slidersFrame = Instance.new("Frame", cpFrame)
            slidersFrame.Size = UDim2.new(1, 0, 0, 110)
            slidersFrame.Position = UDim2.new(0, 0, 0, 36)
            slidersFrame.BackgroundTransparency = 1
            local sfLayout = Instance.new("UIListLayout", slidersFrame)
            sfLayout.SortOrder = Enum.SortOrder.LayoutOrder
            sfLayout.Padding = UDim.new(0, 4)
            local sfPad = Instance.new("UIPadding", slidersFrame)
            sfPad.PaddingLeft = UDim.new(0, 8)
            sfPad.PaddingRight = UDim.new(0, 8)
            sfPad.PaddingTop = UDim.new(0, 4)
            local expanded = false
            local rgbControls = {}
            local function updateColor()
                local newColor = Color3.fromRGB(currentR, currentG, currentB)
                box.BackgroundColor3 = newColor
                core.onFlagChanged(flag, newColor)
                callback(newColor)
            end

            local function makeRGBSlider(colorName, defaultVal, callbackRGB)
                local sFrame = Instance.new("Frame", slidersFrame)
                sFrame.Size = UDim2.new(1, 0, 0, 30)
                sFrame.BackgroundTransparency = 1
                local label = Instance.new("TextLabel", sFrame)
                label.Size = UDim2.new(0, 20, 1, 0)
                label.BackgroundTransparency = 1
                label.Text = colorName
                label.TextColor3 = Color3.fromRGB(200, 200, 200)
                label.Font = Enum.Font.GothamBold
                label.TextSize = 11
                local valLabel = Instance.new("TextLabel", sFrame)
                valLabel.Size = UDim2.new(0, 25, 1, 0)
                valLabel.Position = UDim2.new(1, -25, 0, 0)
                valLabel.BackgroundTransparency = 1
                valLabel.Text = tostring(defaultVal)
                valLabel.TextColor3 = winState.currentTheme.Accent
                valLabel.Font = Enum.Font.GothamMedium
                valLabel.TextSize = 11
                local lane = Instance.new("Frame", sFrame)
                lane.Name = "SliderLane"
                lane.Size = UDim2.new(1, -55, 0, 4)
                lane.Position = UDim2.new(0, 25, 0.5, -2)
                lane.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
                Instance.new("UICorner", lane)
                local fill = Instance.new("Frame", lane)
                fill.Name = "SliderFill"
                fill.Size = UDim2.new(defaultVal / 255, 0, 1, 0)
                fill.BackgroundColor3 = winState.currentTheme.Accent
                Instance.new("UICorner", fill)
                local dot = Instance.new("Frame", lane)
                dot.Name = "SliderDot"
                dot.Size = UDim2.new(0, 12, 0, 12)
                dot.AnchorPoint = Vector2.new(0.5, 0.5)
                dot.Position = UDim2.new(defaultVal / 255, 0, 0.5, 0)
                dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                dot.BorderSizePixel = 0
                dot.ZIndex = 3
                Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
                local dotStroke = winState.createStroke(dot)
                dotStroke.Color = winState.currentTheme.Accent
                dotStroke.Thickness = 2
                rgbControls[colorName] = {Fill = fill, Label = valLabel, Dot = dot}
                local sliderBtn = Instance.new("TextButton", lane)
                sliderBtn.Name = "SliderButton"
                sliderBtn.Size = UDim2.new(1, 0, 3, 0)
                sliderBtn.Position = UDim2.new(0, 0, -1, 0)
                sliderBtn.BackgroundTransparency = 1
                sliderBtn.Text = ""
                local sliding = false
                local lastVal = defaultVal
                local fillTween = nil
                local dotTween = nil
                local function updateSlider(input)
                    local ratio = math.clamp((input.Position.X - lane.AbsolutePosition.X) / lane.AbsoluteSize.X, 0, 1)
                    local finalVal = math.round(ratio * 255)
                    local snappedRatio = finalVal / 255
                    if finalVal ~= lastVal then
                        if fillTween then fillTween:Cancel() end
                        if dotTween then dotTween:Cancel() end
                        fillTween = core.TweenService:Create(fill, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(snappedRatio, 0, 1, 0)})
                        fillTween:Play()
                        dotTween = core.TweenService:Create(dot, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new(snappedRatio, 0, 0.5, 0)})
                        dotTween:Play()
                    else
                        fill.Size = UDim2.new(snappedRatio, 0, 1, 0)
                        dot.Position = UDim2.new(snappedRatio, 0, 0.5, 0)
                    end

                    lastVal = finalVal
                    valLabel.Text = tostring(finalVal)
                    callbackRGB(finalVal)
                end

                sliderBtn.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        sliding = true
                        updateSlider(input)
                    end
                end)

                core.UIS.InputChanged:Connect(function(input)
                    if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        updateSlider(input)
                    end
                end)

                core.UIS.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        sliding = false
                    end
                end)
            end

            makeRGBSlider("R", currentR, function(v) currentR = v updateColor() end)
            makeRGBSlider("G", currentG, function(v) currentG = v updateColor() end)
            makeRGBSlider("B", currentB, function(v) currentB = v updateColor() end)
            top.MouseButton1Click:Connect(function()
                expanded = not expanded
                local targetSize = expanded and UDim2.new(1, 0, 0, 146) or UDim2.new(1, 0, 0, 36)
                core.TweenService:Create(cpFrame, TweenInfo.new(0.2), {Size = targetSize}):Play()
            end)

            library._flagApplies[flag] = function(newVal)
                local nc = newVal
                if type(newVal) == "table" and newVal.r then nc = Color3.new(newVal.r, newVal.g, newVal.b) end
                if typeof(nc) == "Color3" then
                    currentR = math.round(nc.R * 255)
                    currentG = math.round(nc.G * 255)
                    currentB = math.round(nc.B * 255)
                    box.BackgroundColor3 = nc
                    if rgbControls.R then rgbControls.R.Fill.Size = UDim2.new(currentR / 255, 0, 1, 0) rgbControls.R.Dot.Position = UDim2.new(currentR / 255, 0, 0.5, 0) rgbControls.R.Label.Text = tostring(currentR) end
                    if rgbControls.G then rgbControls.G.Fill.Size = UDim2.new(currentG / 255, 0, 1, 0) rgbControls.G.Dot.Position = UDim2.new(currentG / 255, 0, 0.5, 0) rgbControls.G.Label.Text = tostring(currentG) end
                    if rgbControls.B then rgbControls.B.Fill.Size = UDim2.new(currentB / 255, 0, 1, 0) rgbControls.B.Dot.Position = UDim2.new(currentB / 255, 0, 0.5, 0) rgbControls.B.Label.Text = tostring(currentB) end
                    core.onFlagChanged(flag, nc)
                    callback(nc)
                end
            end

            if library._loadedFlags[flag] then callback(default) end
            local colorObj = {}
            function colorObj:SetValue(newVal)
                local nc = newVal
                if type(newVal) == "table" then
                    if newVal.r then
                        if newVal.r > 1 or newVal.g > 1 or newVal.b > 1 then
                            nc = Color3.fromRGB(newVal.r, newVal.g, newVal.b)
                        else
                            nc = Color3.new(newVal.r, newVal.g, newVal.b)
                        end
                    elseif newVal[1] then
                        nc = Color3.fromRGB(newVal[1], newVal[2], newVal[3])
                    end
                end

                if typeof(nc) == "Color3" then
                    currentR = math.round(nc.R * 255)
                    currentG = math.round(nc.G * 255)
                    currentB = math.round(nc.B * 255)
                    box.BackgroundColor3 = nc
                    if rgbControls.R then rgbControls.R.Fill.Size = UDim2.new(currentR / 255, 0, 1, 0) rgbControls.R.Dot.Position = UDim2.new(currentR / 255, 0, 0.5, 0) rgbControls.R.Label.Text = tostring(currentR) end
                    if rgbControls.G then rgbControls.G.Fill.Size = UDim2.new(currentG / 255, 0, 1, 0) rgbControls.G.Dot.Position = UDim2.new(currentG / 255, 0, 0.5, 0) rgbControls.G.Label.Text = tostring(currentG) end
                    if rgbControls.B then rgbControls.B.Fill.Size = UDim2.new(currentB / 255, 0, 1, 0) rgbControls.B.Dot.Position = UDim2.new(currentB / 255, 0, 0.5, 0) rgbControls.B.Label.Text = tostring(currentB) end
                    core.onFlagChanged(flag, nc)
                    callback(nc)
                end
            end

            function colorObj:GetValue()
                return Color3.fromRGB(currentR, currentG, currentB)
            end

            colorObj.Frame = cpFrame
            return colorObj
        end

        function methods:AddTabbox()
            local tabboxBox = Instance.new("Frame", containerFrame)
            tabboxBox.Name = "Tabbox"
            tabboxBox.BackgroundColor3 = winState.currentTheme.SectionBG
            tabboxBox.BackgroundTransparency = winState.bgTrans
            tabboxBox.BorderSizePixel = 0
            tabboxBox.ClipsDescendants = true
            tabboxBox.Size = UDim2.new(1, 0, 0, 0)
            tabboxBox.AutomaticSize = Enum.AutomaticSize.Y
            Instance.new("UICorner", tabboxBox).CornerRadius = UDim.new(0, 6)
            local tabboxStroke = winState.createStroke(tabboxBox, true)
            tabboxStroke.Color = winState.currentTheme.Stroke
            tabboxStroke.Thickness = 1
            local boxLayout = Instance.new("UIListLayout", tabboxBox)
            boxLayout.SortOrder = Enum.SortOrder.LayoutOrder
            local subTabBar = Instance.new("Frame", tabboxBox)
            subTabBar.Name = "SubTabBar"
            subTabBar.Size = UDim2.new(1, 0, 0, 0)
            subTabBar.AutomaticSize = Enum.AutomaticSize.Y
            subTabBar.BackgroundTransparency = 1
            subTabBar.LayoutOrder = 1
            local subTabPad = Instance.new("UIPadding", subTabBar)
            subTabPad.PaddingLeft = UDim.new(0, 6)
            subTabPad.PaddingRight = UDim.new(0, 6)
            subTabPad.PaddingTop = UDim.new(0, 6)
            subTabPad.PaddingBottom = UDim.new(0, 6)
            local subTabLayout = Instance.new("UIListLayout", subTabBar)
            subTabLayout.FillDirection = Enum.FillDirection.Horizontal
            subTabLayout.SortOrder = Enum.SortOrder.LayoutOrder
            subTabLayout.Padding = UDim.new(0, 4)
            local subTabPages = Instance.new("Frame", tabboxBox)
            subTabPages.Name = "SubTabPages"
            subTabPages.Size = UDim2.new(1, 0, 0, 0)
            subTabPages.AutomaticSize = Enum.AutomaticSize.Y
            subTabPages.BackgroundTransparency = 1
            subTabPages.LayoutOrder = 2
            local subTabMethods = {}
            subTabMethods.SubTabs = {}
            subTabMethods.CurrentSubTab = nil
            function subTabMethods:AddTab(subTabName)
                local subTabBtn = Instance.new("TextButton", subTabBar)
                subTabBtn.Name = subTabName .. "Btn"
                subTabBtn.Size = UDim2.new(0, 0, 0, 24)
                subTabBtn.AutomaticSize = Enum.AutomaticSize.X
                subTabBtn.BackgroundColor3 = winState.currentTheme.ButtonBG
                subTabBtn.BackgroundTransparency = winState.bgTrans
                subTabBtn.Text = subTabName
                subTabBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
                subTabBtn.Font = Enum.Font.GothamMedium
                subTabBtn.TextSize = 11
                Instance.new("UICorner", subTabBtn).CornerRadius = UDim.new(0, 4)
                local btnPadding = Instance.new("UIPadding", subTabBtn)
                btnPadding.PaddingLeft = UDim.new(0, 8)
                btnPadding.PaddingRight = UDim.new(0, 8)
                local btnStroke = winState.createStroke(subTabBtn)
                btnStroke.Color = winState.currentTheme.Stroke
                btnStroke.Thickness = 1
                local subPage = Instance.new("Frame", subTabPages)
                subPage.Name = subTabName .. "Page"
                subPage.Size = UDim2.new(1, 0, 0, 0)
                subPage.AutomaticSize = Enum.AutomaticSize.Y
                subPage.BackgroundTransparency = 1
                subPage.Visible = false
                local subPagePad = Instance.new("UIPadding", subPage)
                subPagePad.PaddingLeft = UDim.new(0, 6)
                subPagePad.PaddingRight = UDim.new(0, 6)
                subPagePad.PaddingBottom = UDim.new(0, 6)
                local subPageLayout = Instance.new("UIListLayout", subPage)
                subPageLayout.SortOrder = Enum.SortOrder.LayoutOrder
                subPageLayout.Padding = UDim.new(0, 6)
                subTabBtn.MouseButton1Click:Connect(function()
                    for _, tabData in ipairs(subTabMethods.SubTabs) do
                        tabData.Button.BackgroundColor3 = winState.currentTheme.ButtonBG
                        tabData.Button.TextColor3 = Color3.fromRGB(180, 180, 180)
                        tabData.Page.Visible = false
                    end

                    subTabBtn.BackgroundColor3 = winState.currentTheme.Accent
                    subTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    subPage.Visible = true
                    subTabMethods.CurrentSubTab = subPage
                end)

                if #subTabMethods.SubTabs == 0 then
                    subTabBtn.BackgroundColor3 = winState.currentTheme.Accent
                    subTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    subPage.Visible = true
                    subTabMethods.CurrentSubTab = subPage
                end

                local tabData = {Button = subTabBtn, Page = subPage}
                table.insert(subTabMethods.SubTabs, tabData)
                return winState.makeElementMethods(subPage)
            end

            return subTabMethods
        end

        return methods
    end

    function window:AddTab(tabName, iconName)
        local tabIndex = #self.Tabs + 1
        local button, iconImg, buttonLabel = winState.makeButton(tabName.."Btn", iconName or "code", tabName)
        local page = Instance.new("Frame", winState.ContentHolder)
        page.Name = tabName
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.Visible = false
        page.ClipsDescendants = true
        local pad = Instance.new("UIPadding", page)
        pad.PaddingLeft = UDim.new(0, 10)
        pad.PaddingTop = UDim.new(0, 10)
        pad.PaddingRight = UDim.new(0, 10)
        pad.PaddingBottom = UDim.new(0, 10)
        local frame = Instance.new("Frame", page)
        frame.Name = "Card"
        frame.Size = UDim2.new(1, 0, 1, 0)
        frame.BackgroundColor3 = winState.currentTheme.MainBG
        frame.BackgroundTransparency = winState.bgTrans
        frame.BorderSizePixel = 0
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
        local fstroke = winState.createStroke(frame, true)
        fstroke.Color = winState.currentTheme.Stroke
        fstroke.Thickness = 2.5
        local scroll = Instance.new("ScrollingFrame", frame)
        scroll.Name = "Scroll"
        scroll.Size = UDim2.new(1, -24, 1, -24)
        scroll.Position = UDim2.new(0, 12, 0, 12)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 3
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        local sPad = Instance.new("UIPadding", scroll)
        sPad.PaddingLeft = UDim.new(0, 6)
        sPad.PaddingRight = UDim.new(0, 6)
        sPad.PaddingTop = UDim.new(0, 6)
        sPad.PaddingBottom = UDim.new(0, 16 / winState.UIScale.Scale)
        winState.UIScale:GetPropertyChangedSignal("Scale"):Connect(function()
            sPad.PaddingBottom = UDim.new(0, 16 / winState.UIScale.Scale)
        end)

        local hlayout = Instance.new("UIListLayout", scroll)
        hlayout.FillDirection = Enum.FillDirection.Vertical
        hlayout.Padding = UDim.new(0, 6)
        hlayout.SortOrder = Enum.SortOrder.LayoutOrder
        local tabData = {Name = tabName, Page = page, Button = button, Icon = iconImg, Label = buttonLabel, Scroll = scroll, Index = tabIndex, SearchMatch = true}
        winState.selectTab = function(targetTab)
            if not targetTab then return end
            if window.CurrentTab and window.CurrentTab.Index ~= targetTab.Index then
                local oldTab = window.CurrentTab
                oldTab.Button.BackgroundColor3 = winState.currentTheme.ButtonBG
                oldTab.Icon.ImageColor3 = winState.currentTheme.IconCl
                if oldTab.Label then oldTab.Label.TextColor3 = Color3.fromRGB(180, 180, 180) end
                oldTab.Page.Visible = false
            end

            targetTab.Button.BackgroundColor3 = winState.currentTheme.Accent
            targetTab.Icon.ImageColor3 = Color3.fromRGB(255, 255, 255)
            if targetTab.Label then targetTab.Label.TextColor3 = Color3.fromRGB(255, 255, 255) end
            targetTab.Page.Position = UDim2.new(0, 0, 0, 0)
            targetTab.Page.Visible = true
            if winState.tabLabel then
                winState.tabLabel.Text = targetTab.Name
                winState.tabLabel.TextTransparency = 0
            end

            window.CurrentTab = targetTab
        end

        button.MouseButton1Click:Connect(function()
            if window.CurrentTab and window.CurrentTab.Index ~= tabIndex then
                winState.selectTab(tabData)
            end
        end)

        table.insert(winState.searchTabs, tabData)

        local tabObj = winState.makeElementMethods(scroll)
        function tabObj:AddSection(cfg)
            cfg = cfg or {}
            local title = cfg.title or ""
            local iconValue = cfg.icon or ""
            local opened = cfg.opened
            if opened == nil then opened = true end
            local sectionBox = Instance.new("Frame", scroll)
            sectionBox.Name = (title ~= "" and title or "Section").."Section"
            sectionBox.BackgroundColor3 = winState.currentTheme.SectionBG
            sectionBox.BackgroundTransparency = winState.bgTrans
            sectionBox.BorderSizePixel = 0
            sectionBox.ClipsDescendants = true
            sectionBox.Size = UDim2.new(1, 0, 0, 0)
            sectionBox.AutomaticSize = Enum.AutomaticSize.Y
            Instance.new("UICorner", sectionBox).CornerRadius = UDim.new(0, 6)
            local stroke = winState.createStroke(sectionBox, true)
            stroke.Color = winState.currentTheme.Stroke
            stroke.Thickness = 1
            local boxList = Instance.new("UIListLayout", sectionBox)
            boxList.SortOrder = Enum.SortOrder.LayoutOrder
            boxList.Padding = UDim.new(0, 0)
            local headerBtn = Instance.new("TextButton", sectionBox)
            headerBtn.Name = "Header"
            headerBtn.Size = UDim2.new(1, 0, 0, 38)
            headerBtn.BackgroundTransparency = 1
            headerBtn.Text = ""
            headerBtn.LayoutOrder = 1
            headerBtn.AutoButtonColor = false
            headerBtn.ClipsDescendants = true
            local hPad = Instance.new("UIPadding", headerBtn)
            hPad.PaddingLeft = UDim.new(0, 10)
            hPad.PaddingRight = UDim.new(0, 10)
            local leftIcon = Instance.new("ImageLabel", headerBtn)
            leftIcon.Name = "LeftIcon"
            leftIcon.Size = UDim2.new(0, 18, 0, 18)
            leftIcon.Position = UDim2.new(0, 0, 0.5, -9)
            leftIcon.BackgroundTransparency = 1
            leftIcon.Image = core.resolveIcon(iconValue, "section")
            leftIcon.ImageColor3 = winState.currentTheme.IconCl
            leftIcon.Visible = iconValue ~= ""
            local titleLabel = Instance.new("TextLabel", headerBtn)
            titleLabel.Name = "Title"
            titleLabel.BackgroundTransparency = 1
            titleLabel.Position = UDim2.new(0, iconValue ~= "" and 26 or 0, 0, 0)
            titleLabel.Size = UDim2.new(1, -40, 1, 0)
            titleLabel.Font = Enum.Font.GothamMedium
            titleLabel.TextSize = 13
            titleLabel.TextColor3 = Color3.fromRGB(235, 235, 235)
            titleLabel.TextXAlignment = Enum.TextXAlignment.Left
            titleLabel.Text = title ~= "" and title or "Section"
            local chevron = Instance.new("ImageLabel", headerBtn)
            chevron.Name = "Chevron"
            chevron.Size = UDim2.new(0, 16, 0, 16)
            chevron.AnchorPoint = Vector2.new(1, 0.5)
            chevron.Position = UDim2.new(1, 0, 0.5, 0)
            chevron.BackgroundTransparency = 1
            chevron.Image = opened and core.resolveIcon("chevron-up", "chevron-up") or core.resolveIcon("chevron-down", "chevron-down")
            chevron.ImageColor3 = Color3.fromRGB(180, 180, 180)
            local content = Instance.new("Frame", sectionBox)
            content.Name = "Content"
            content.Size = UDim2.new(1, 0, 0, 0)
            content.AutomaticSize = opened and Enum.AutomaticSize.Y or Enum.AutomaticSize.None
            content.BackgroundTransparency = 1
            content.LayoutOrder = 2
            content.ClipsDescendants = true
            content.Visible = opened
            local cPad = Instance.new("UIPadding", content)
            cPad.PaddingLeft = UDim.new(0, 6)
            cPad.PaddingRight = UDim.new(0, 6)
            cPad.PaddingTop = UDim.new(0, 2)
            cPad.PaddingBottom = UDim.new(0, 6)
            local cLayout = Instance.new("UIListLayout", content)
            cLayout.SortOrder = Enum.SortOrder.LayoutOrder
            cLayout.Padding = UDim.new(0, 6)
            local isOpen = opened
            local tweening = false
            local function toggleSection()
                if tweening then return end
                tweening = true
                isOpen = not isOpen
                chevron.Image = isOpen and core.resolveIcon("chevron-up", "chevron-up") or core.resolveIcon("chevron-down", "chevron-down")
                if isOpen then
                    content.Visible = true
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, 0)
                    local target = cLayout.AbsoluteContentSize.Y + cPad.PaddingTop.Offset + cPad.PaddingBottom.Offset
                    local tw = core.TweenService:Create(content, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0,
target)})
                    tw:Play()
                    tw.Completed:Wait()
                    content.AutomaticSize = Enum.AutomaticSize.Y
                    content.Size = UDim2.new(1, 0, 0, 0)
                    tweening = false
                else
                    local cur = cLayout.AbsoluteContentSize.Y + cPad.PaddingTop.Offset + cPad.PaddingBottom.Offset
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, cur)
                    task.wait()
                    local tw = core.TweenService:Create(content, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0,
0)})
                    tw:Play()
                    tw.Completed:Wait()
                    content.Visible = false
                    tweening = false
                end
            end

            headerBtn.MouseButton1Click:Connect(toggleSection)
            local contentMethods = winState.makeElementMethods(content)
            contentMethods._SectionBox = sectionBox
            return contentMethods
        end

        tabObj.section = tabObj.AddSection
        function tabObj:AddTabbox()
            local tabboxBox = Instance.new("Frame", scroll)
            tabboxBox.Name = "Tabbox"
            tabboxBox.BackgroundColor3 = winState.currentTheme.SectionBG
            tabboxBox.BackgroundTransparency = winState.bgTrans
            tabboxBox.BorderSizePixel = 0
            tabboxBox.ClipsDescendants = true
            tabboxBox.Size = UDim2.new(1, 0, 0, 0)
            tabboxBox.AutomaticSize = Enum.AutomaticSize.Y
            Instance.new("UICorner", tabboxBox).CornerRadius = UDim.new(0, 6)
            local tabboxStroke = winState.createStroke(tabboxBox, true)
            tabboxStroke.Color = winState.currentTheme.Stroke
            tabboxStroke.Thickness = 1
            local boxLayout = Instance.new("UIListLayout", tabboxBox)
            boxLayout.SortOrder = Enum.SortOrder.LayoutOrder
            local subTabBar = Instance.new("Frame", tabboxBox)
            subTabBar.Name = "SubTabBar"
            subTabBar.Size = UDim2.new(1, 0, 0, 0)
            subTabBar.AutomaticSize = Enum.AutomaticSize.Y
            subTabBar.BackgroundTransparency = 1
            subTabBar.LayoutOrder = 1
            local subTabPad = Instance.new("UIPadding", subTabBar)
            subTabPad.PaddingLeft = UDim.new(0, 6)
            subTabPad.PaddingRight = UDim.new(0, 6)
            subTabPad.PaddingTop = UDim.new(0, 6)
            subTabPad.PaddingBottom = UDim.new(0, 6)
            local subTabLayout = Instance.new("UIListLayout", subTabBar)
            subTabLayout.FillDirection = Enum.FillDirection.Horizontal
            subTabLayout.SortOrder = Enum.SortOrder.LayoutOrder
            subTabLayout.Padding = UDim.new(0, 4)
            local subTabPages = Instance.new("Frame", tabboxBox)
            subTabPages.Name = "SubTabPages"
            subTabPages.Size = UDim2.new(1, 0, 0, 0)
            subTabPages.AutomaticSize = Enum.AutomaticSize.Y
            subTabPages.BackgroundTransparency = 1
            subTabPages.LayoutOrder = 2
            local subTabMethods = {}
            subTabMethods.SubTabs = {}
            subTabMethods.CurrentSubTab = nil
            function subTabMethods:AddTab(subTabName)
                local subTabBtn = Instance.new("TextButton", subTabBar)
                subTabBtn.Name = subTabName .. "Btn"
                subTabBtn.Size = UDim2.new(0, 0, 0, 24)
                subTabBtn.AutomaticSize = Enum.AutomaticSize.X
                subTabBtn.BackgroundColor3 = winState.currentTheme.ButtonBG
                subTabBtn.BackgroundTransparency = winState.bgTrans
                subTabBtn.Text = subTabName
                subTabBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
                subTabBtn.Font = Enum.Font.GothamMedium
                subTabBtn.TextSize = 11
                local btnCorner = Instance.new("UICorner", subTabBtn)
                btnCorner.CornerRadius = UDim.new(0, 4)
                local btnPadding = Instance.new("UIPadding", subTabBtn)
                btnPadding.PaddingLeft = UDim.new(0, 8)
                btnPadding.PaddingRight = UDim.new(0, 8)
                local btnStroke = winState.createStroke(subTabBtn)
                btnStroke.Color = winState.currentTheme.Stroke
                btnStroke.Thickness = 1
                local subPage = Instance.new("Frame", subTabPages)
                subPage.Name = subTabName .. "Page"
                subPage.Size = UDim2.new(1, 0, 0, 0)
                subPage.AutomaticSize = Enum.AutomaticSize.Y
                subPage.BackgroundTransparency = 1
                subPage.Visible = false
                local subPagePad = Instance.new("UIPadding", subPage)
                subPagePad.PaddingLeft = UDim.new(0, 6)
                subPagePad.PaddingRight = UDim.new(0, 6)
                subPagePad.PaddingBottom = UDim.new(0, 6)
                local subPageLayout = Instance.new("UIListLayout", subPage)
                subPageLayout.SortOrder = Enum.SortOrder.LayoutOrder
                subPageLayout.Padding = UDim.new(0, 6)
                subTabBtn.MouseButton1Click:Connect(function()
                    for _, tabData in ipairs(subTabMethods.SubTabs) do
                        tabData.Button.BackgroundColor3 = winState.currentTheme.ButtonBG
                        tabData.Button.TextColor3 = Color3.fromRGB(180, 180, 180)
                        tabData.Page.Visible = false
                    end

                    subTabBtn.BackgroundColor3 = winState.currentTheme.Accent
                    subTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    subPage.Visible = true
                    subTabMethods.CurrentSubTab = subPage
                end)

                if #subTabMethods.SubTabs == 0 then
                    subTabBtn.BackgroundColor3 = winState.currentTheme.Accent
                    subTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    subPage.Visible = true
                    subTabMethods.CurrentSubTab = subPage
                end

                local tabData = {Button = subTabBtn, Page = subPage}
                table.insert(subTabMethods.SubTabs, tabData)
                return winState.makeElementMethods(subPage)
            end

            return subTabMethods
        end

        if tabIndex == 1 then
            winState.selectTab(tabData)
        end

        table.insert(window.Tabs, tabObj)
        if winState.searchFtr and winState.searchQuery ~= "" then winState.applySearch() end
        return tabObj
    end

    function window:AddLoadingScreen(opts)
        winState.loadingScreenUsed = true
        opts = opts or {}
        local loadTitle = opts.title
        if loadTitle == nil or loadTitle == "" then loadTitle = "fire ui" end
        local loadText = opts.textload
        if loadText == nil then loadText = opts.TextLoad end
        if loadText == nil then loadText = "" end
        local showIndicator = opts.indicatorload
        if showIndicator == nil then showIndicator = opts.IndicatorLoad end
        if showIndicator == nil then showIndicator = true end
        local loadDuration = opts.duration or opts.Duration or 5
        if type(loadDuration) ~= "number" or loadDuration <= 0 then loadDuration = 5 end
        winState.MainUI.Visible = false
        winState.applyFade(winState.MainUI, 0, false)
        winState.MainUI.Position = UDim2.new(0.5, 0, 1.5, 0)
        winState.ToggleUI.Visible = false
        winState.macBubbleHidden = true
        winState.macBubbleOpen = false
        winState.updateMacBubble()
        winState.infoTagVisible = false
        winState.infoTagDragging = false
        winState.infoTag.Visible = false
        winState.infoTag.Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, -50)
        winState.loadingBlurActive = true
        local loadBlur = winState.ensureBlurEffect()
        loadBlur.Size = 0
        core.TweenService:Create(loadBlur, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = 24}):Play()
        local loadingFrame = Instance.new("Frame", core.ScreenGui)
        loadingFrame.Name = "LoadingScreen"
        loadingFrame.Size = UDim2.new(0, 2000, 0, 2000)
        loadingFrame.AnchorPoint = Vector2.new(0.5, 0.5)
        loadingFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
        loadingFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        loadingFrame.BackgroundTransparency = 1
        loadingFrame.BorderSizePixel = 0
        loadingFrame.ZIndex = 100
        loadingFrame.ClipsDescendants = false
        local centerHolder = Instance.new("Frame", loadingFrame)
        centerHolder.Name = "Center"
        centerHolder.Size = UDim2.new(0, 0, 0, 0)
        centerHolder.AutomaticSize = Enum.AutomaticSize.XY
        centerHolder.AnchorPoint = Vector2.new(0.5, 0.5)
        centerHolder.Position = UDim2.new(0.5, 0, 0.5, 0)
        centerHolder.BackgroundTransparency = 1
        centerHolder.BorderSizePixel = 0
        centerHolder.ZIndex = 101
        local centerLayout = Instance.new("UIListLayout", centerHolder)
        centerLayout.FillDirection = Enum.FillDirection.Vertical
        centerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        centerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        centerLayout.SortOrder = Enum.SortOrder.LayoutOrder
        centerLayout.Padding = UDim.new(0, 10)
        local titleLabel = Instance.new("TextLabel", centerHolder)
        titleLabel.Name = "LoadTitle"
        titleLabel.Size = UDim2.new(0, 0, 0, 0)
        titleLabel.AutomaticSize = Enum.AutomaticSize.XY
        titleLabel.BackgroundTransparency = 1
        titleLabel.Text = loadTitle
        titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        titleLabel.Font = Enum.Font.GothamBold
        titleLabel.TextSize = 34
        titleLabel.TextXAlignment = Enum.TextXAlignment.Center
        titleLabel.TextYAlignment = Enum.TextYAlignment.Center
        titleLabel.TextTransparency = 1
        titleLabel.LayoutOrder = 1
        titleLabel.ZIndex = 101
        local titleGradient = Instance.new("UIGradient", titleLabel)
        titleGradient.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)), ColorSequenceKeypoint.new(1,
winState.currentTheme.Accent)})
        titleGradient.Rotation = 0
        local titleStroke = Instance.new("UIStroke", titleLabel)
        titleStroke.Color = winState.currentTheme.Accent
        titleStroke.Thickness = 1
        titleStroke.Transparency = 1
        local textloadLabel = Instance.new("TextLabel", centerHolder)
        textloadLabel.Name = "TextLoad"
        textloadLabel.Size = UDim2.new(0, 0, 0, 0)
        textloadLabel.AutomaticSize = Enum.AutomaticSize.XY
        textloadLabel.BackgroundTransparency = 1
        textloadLabel.Text = loadText
        textloadLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
        textloadLabel.Font = Enum.Font.GothamMedium
        textloadLabel.TextSize = 13
        textloadLabel.TextXAlignment = Enum.TextXAlignment.Center
        textloadLabel.TextYAlignment = Enum.TextYAlignment.Center
        textloadLabel.TextTransparency = 1
        textloadLabel.LayoutOrder = 2
        textloadLabel.ZIndex = 101
        textloadLabel.Visible = showIndicator
        local indicatorTrack = Instance.new("Frame", centerHolder)
        indicatorTrack.Name = "IndicatorTrack"
        indicatorTrack.Size = UDim2.new(0, 250, 0, 6)
        indicatorTrack.BackgroundColor3 = winState.currentTheme.SectionBG
        indicatorTrack.BackgroundTransparency = 1
        indicatorTrack.BorderSizePixel = 0
        indicatorTrack.LayoutOrder = 3
        indicatorTrack.ZIndex = 101
        indicatorTrack.Visible = showIndicator
        Instance.new("UICorner", indicatorTrack).CornerRadius = UDim.new(0, 3)
        local indicatorFill = Instance.new("Frame", indicatorTrack)
        indicatorFill.Name = "IndicatorFill"
        indicatorFill.Size = UDim2.new(0, 0, 1, 0)
        indicatorFill.BackgroundColor3 = winState.currentTheme.Accent
        indicatorFill.BackgroundTransparency = 1
        indicatorFill.BorderSizePixel = 0
        indicatorFill.ZIndex = 102
        Instance.new("UICorner", indicatorFill).CornerRadius = UDim.new(0, 3)
        local loadingObj = {}
        local function setTextLoad(a, b)
            local txt = b ~= nil and b or a
            if type(txt) == "table" then return end
            textloadLabel.Text = tostring(txt)
            if tostring(txt) ~= "" then textloadLabel.Visible = true end
        end

        loadingObj.SetTextLoad = setTextLoad
        window.SetTextLoad = setTextLoad
        task.spawn(function()
            local fadeIn = core.TweenService:Create(loadingFrame, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency =
0.25})
            fadeIn:Play()
            fadeIn.Completed:Wait()
            local titleIn = core.TweenService:Create(titleLabel, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0})
            local strokeIn = core.TweenService:Create(titleStroke, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 0.3})
            titleIn:Play()
            strokeIn:Play()
            titleIn.Completed:Wait()
            if showIndicator then
                local textIn = core.TweenService:Create(textloadLabel, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0})
                local trackIn = core.TweenService:Create(indicatorTrack, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency
 = 0})
                local fillIn = core.TweenService:Create(indicatorFill, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency =
 0})
                textIn:Play()
                trackIn:Play()
                fillIn:Play()
                fillIn.Completed:Wait()
                local startTick = tick()
                while true do
                    local elapsed = tick() - startTick
                    local tp = elapsed / loadDuration
                    if tp >= 1 then
                        indicatorFill.Size = UDim2.new(1, 0, 1, 0)
                        break
                    end

                    local prog = 0
                    if tp < 0.3 then
                        local p = tp / 0.3
                        prog = 0.70 * (1 - (1 - p) * (1 - p))
                    elseif tp < 0.8 then
                        local p = (tp - 0.3) / 0.5
                        prog = 0.70 + 0.29 * p
                    else
                        prog = 0.99
                    end

                    indicatorFill.Size = UDim2.new(prog, 0, 1, 0)
                    task.wait(0.03)
                end
            else
                task.wait(0.3)
            end

            local mainShown = false
            local conn = nil
            conn = loadingFrame:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
                if not mainShown and loadingFrame.BackgroundTransparency >= 0.9 then
                    mainShown = true
                    if conn then conn:Disconnect() end
                    winState.MainUI.Visible = true
                    winState.MainUI.Position = UDim2.new(0.5, 0, 1.5, 0)
                    winState.applyFade(winState.MainUI, 0, false)
                    winState.showMainUI()
                    if winState.infoTagAtStart then
                        winState.infoTagVisible = true
                        winState.infoTag.Visible = true
                        winState.infoTag.Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, -50)
                        winState.infoTagTween = core.TweenService:Create(winState.infoTag, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, 12)})
                        winState.infoTagTween:Play()
                    end
                end
            end)

            local fadeInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            core.TweenService:Create(loadingFrame, fadeInfo, {BackgroundTransparency = 1}):Play()
            core.TweenService:Create(titleLabel, fadeInfo, {TextTransparency = 1}):Play()
            core.TweenService:Create(titleStroke, fadeInfo, {Transparency = 1}):Play()
            if showIndicator then
                core.TweenService:Create(textloadLabel, fadeInfo, {TextTransparency = 1}):Play()
                core.TweenService:Create(indicatorTrack, fadeInfo, {BackgroundTransparency = 1}):Play()
                core.TweenService:Create(indicatorFill, fadeInfo, {BackgroundTransparency = 1}):Play()
            end

            task.wait(0.65)
            if not mainShown then
                winState.MainUI.Visible = true
                winState.MainUI.Position = UDim2.new(0.5, 0, 1.5, 0)
                winState.applyFade(winState.MainUI, 0, false)
                winState.showMainUI()
                if winState.infoTagAtStart and not winState.infoTagVisible then
                    winState.infoTagVisible = true
                    winState.infoTag.Visible = true
                    winState.infoTag.Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, -50)
                    winState.infoTagTween = core.TweenService:Create(winState.infoTag, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new(winState.infoTagX.Scale, winState.infoTagX.Offset, 0, 12)})
                    winState.infoTagTween:Play()
                end
            end

            winState.loadingBlurActive = false
            if not winState.useBlur then
                if winState.blurEffect then
                    local fadeBlur = core.TweenService:Create(winState.blurEffect, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = 0})
                    fadeBlur:Play()
                    fadeBlur.Completed:Connect(function()
                        if not winState.useBlur and not winState.loadingBlurActive then
                            if winState.blurEffect then winState.blurEffect:Destroy() end
                            winState.blurEffect = nil
                        end
                    end)
                end
            end

            loadingFrame:Destroy()
        end)

        return loadingObj
    end

    return window
end

return library
