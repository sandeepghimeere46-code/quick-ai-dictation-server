uiLanguages = {
  ["Arabic"] = "Arabic",
  ["Bengali"] = "Bengali",
  ["Chinese"] = "chinese",
  ["Danish"] = "danish",
  ["English"] = "English",
  ["Hindi"] = "Hindi",
  ["Indonesian"] = "Indonesian",
  ["Nepali"] = "Nepali",
  ["Persian"] = "Persian",
  ["Pigeon (Nigeria)"] = "Pigeon (nigeria)",
  ["Polish"] = "Polish",
  ["Portuguese (Brazil)"] = "Portuguese (Brazil)",
  ["Russian"] = "Russian",
  ["Spanish"] = "Spanish",
  ["Thai"] = "Thai",
  ["Turkish"] = "Turkish",
  ["Vietnamese"] = "Vietnamese",
}

require("import")
import("android.speech.*")
import("android.speech.tts.*")
import("android.content.*")
import("android.widget.*")
import("android.view.*")
import("cjson")
if cjson == nil then
  local okCJ, modCJ = pcall(require, "cjson")
  if okCJ and modCJ then
    cjson = modCJ
  end
end
import("android.net.Uri")
import("com.androlua.Ticker")
import("android.media.MediaPlayer")
import("java.io.*")
import("java.util.Locale")
import("android.hardware.*")
import("android.os.PowerManager")

context = this or service
local prefs = context.getSharedPreferences("quick_ai_dictation_prefs", Context.MODE_PRIVATE)
local prefsEditor = prefs.edit()

pluginDir = (package.searchpath("main", package.path) or ""):match("(.*)main%.lua") or "/sdcard/解说/Plugins/Quick AI Dictation/"
dataDir = "/storage/emulated/0/Download/Quick AI Dictation/"

function getPrefString(key, defaultVal)
  local ok, res = pcall(function()
    return prefs.getString(key, defaultVal)
  end)
  if ok and res ~= nil then
    return res
  end
  return defaultVal
end

function save(key, value)
  pcall(function()
    if type(value) == "boolean" then
      prefsEditor.putBoolean(key, value)
    else
      prefsEditor.putString(key, tostring(value))
    end
    prefsEditor.apply()
  end)
end

function trim(arg)
  if not arg then
    return ""
  end
  return tostring(arg):match("^%s*(.-)%s*$") or ""
end

function fixPunct(arg)
  if not arg or arg == "" then
    return ""
  end
  local s = tostring(arg):gsub("\r\n", "\n"):gsub("\r", "\n")
  local saved = {}
  local function protect(pat)
    s = s:gsub(pat, function(tok)
      table.insert(saved, tok)
      return "\1QADTOK" .. #saved .. "\2"
    end)
  end
  protect("https?://%S+")
  protect("[%w._%+%-%d]+@[%w%.%-]+%.%a+")
  protect("%d+[%.%,]%d+[%.%,%d]*")
  protect("%f[%w]v%d+%.%d+[%.%d]*")

  s = s:gsub("[ \t]+([%.%?%,!])", "%1")
  s = s:gsub("([%?%!%,])([^%s\"%)%]%\2\n])", "%1 %2")
  s = s:gsub("%.([^%s%.%\n\"%)%]%\2%d])", ". %1")
  s = s:gsub("[ \t]+", " ")
  s = s:gsub("[ \t]+\n", "\n"):gsub("\n[ \t]+", "\n")
  s = s:gsub("\1QADTOK(%d+)\2", function(idx)
    return saved[tonumber(idx)] or ""
  end)
  return s:match("^[ \t]*(.-)[ \t]*$") or ""
end

function urlEncode(arg)
  return tostring(arg):gsub("\n", "\r\n"):gsub("([^%w %-%_%.%~])", function(arg2)
    local b1, b2 = string.byte(arg2)
    return string.format("%%%02X", b1, b2)
  end):gsub(" ", "+")
end

function t(arg, arg2)
  local val = translationStrings and translationStrings[arg]
  val = arg2 or val
  if not val and not arg2 then
    val = arg
  end
  return val
end

function speak(arg)
  service.speak(arg)
end

function vibrate(arg)
  pcall(function()
    local vib = context.getSystemService(Context.VIBRATOR_SERVICE)
    if vib then
      vib.vibrate(arg or 40)
    end
  end)
end

function ensureDirExists(dirPath)
  pcall(function()
    if File then
      local f = File(dirPath)
      if f and not f.exists() then
        f.mkdirs()
      end
    end
  end)
end

local function prepareLayoutAccessibility(node, fallbackTitle, backRef)
  if type(node) ~= "table" then return end
  local cls = node[1]
  local isInteractive = (cls == Button or cls == Switch or cls == CheckBox or cls == EditText or cls == Spinner or cls == SeekBar or cls == RadioButton or cls == ToggleButton)
  if isInteractive and node.contentDescription == nil then
    local desc = node.text or node.hint or fallbackTitle
    if desc and tostring(desc) ~= "" then
      node.contentDescription = tostring(desc)
    end
  end
  if backRef and backRef.fn == nil and type(node.onClick) == "function" then
    local lbl = tostring(node.text or "")
    if lbl == "Back" or (type(t) == "function" and lbl == t("Back")) then
      backRef.fn = node.onClick
    end
  end
  for i = 1, #node do
    if type(node[i]) == "table" then
      prepareLayoutAccessibility(node[i], fallbackTitle, backRef)
    end
  end
end

function dlgCreate(title, layout2, onBackFn)
  local backRef = { fn = (type(onBackFn) == "function" and onBackFn) or nil }
  prepareLayoutAccessibility(layout2, title, backRef)
  local d = LuaDialog(this)
  d.setTitle(title)
  d.setView(loadlayout(layout2))
  pcall(function() d.setCancelable(true) end)
  pcall(function()
    if luajava and luajava.createProxy and d.setOnKeyListener then
      local backKeyCode = (KeyEvent and KeyEvent.KEYCODE_BACK) or 4
      local actionDown = (KeyEvent and KeyEvent.ACTION_DOWN) or 0
      local actionUp = (KeyEvent and KeyEvent.ACTION_UP) or 1
      d.setOnKeyListener(luajava.createProxy("android.content.DialogInterface$OnKeyListener", {
        onKey = function(_, keyCode, event)
          if keyCode == backKeyCode then
            local act = event and event.getAction and event.getAction()
            if act == actionDown then
              return true
            elseif act == actionUp then
              if type(backRef.fn) == "function" then
                pcall(backRef.fn)
              else
                pcall(function() d.dismiss() end)
              end
              return true
            end
          end
          return false
        end,
      }))
    end
  end)
  d.show()
  return d
end

local function speakAndVibrate(arg)
  vibrate(100)
  service.postSpeak(200, arg)
end

local DEFAULT_PROVIDER_NAME = "Quick Dictate Pro"
local DEFAULT_AI_MODELS = {
  "Quick Dictate Pro",
  "Quick Dictate Pro (Fast)",
  "Quick Dictate Pro (Smart)",
}

local function isDefaultAIModelValid(name)
  for _, m in ipairs(DEFAULT_AI_MODELS) do
    if m == name then
      return true
    end
  end
  return false
end

local function normalizeDefaultAIModel(name)
  local trimmed = trim(name or "")
  if isDefaultAIModelValid(trimmed) then
    return trimmed
  end
  return DEFAULT_PROVIDER_NAME
end

local function getAIModelOptions()
  return DEFAULT_AI_MODELS
end

local function normalizeInsertMode(val, defaultVal)
  local v = trim(val or "")
  if v == "clear_and_insert" or v == "insert_without_clearing" then
    return v
  end
  return defaultVal
end

settings = {
  selectedLanguage = prefs.getString("selected_language", "English (United States)"),
  selectedTargetLanguage = prefs.getString("selected_target_language", "English (United States)"),
  selectedModel = normalizeDefaultAIModel(prefs.getString("selected_model", DEFAULT_PROVIDER_NAME)),
  copyToClipboard = prefs.getBoolean("copy_to_clipboard", false),
  useAIMode = prefs.getBoolean("use_ai_mode", true),
  addEmoji = prefs.getBoolean("add_emoji", true),
  selectiveEmojiMode = prefs.getBoolean("selective_emoji_mode", false),
  playSound = prefs.getBoolean("play_sound", true),
  vibrateOnStartEnd = prefs.getBoolean("vibrate_on_start_end", true),
  translateText = prefs.getBoolean("translate_text", false),
  selectedMode = prefs.getString("selected_mode", "normal"),
  customStylePrompt = prefs.getString("custom_style_prompt", ""),
  customStylesJson = prefs.getString("custom_styles_json", ""),
  savedProfilesJson = prefs.getString("saved_profiles_json", ""),
  recentTextStyles = prefs.getString("recent_text_styles", ""),
  applyStyleInChat = prefs.getBoolean("apply_style_in_chat", false),
  smartEmojiGuard = prefs.getBoolean("smart_emoji_guard", true),
  enableAppStyleRules = prefs.getBoolean("enable_app_style_rules", false),
  appStyleRulesJson = prefs.getString("app_style_rules_json", ""),
  rewriteDepth = prefs.getString("rewrite_depth", "balanced"),
  spokenCommands = prefs.getBoolean("spoken_commands", false),
  speechTimeoutMs = tonumber(prefs.getString("speech_timeout_ms", "0")) or 0,
  useContinuousVoiceDictation = prefs.getBoolean("use_continuous_voice_dictation", false),
  useCustomMode = prefs.getBoolean("use_custom_mode", false),
  voiceInsertMode = normalizeInsertMode(prefs.getString("voice_insert_mode", "insert_without_clearing"), "insert_without_clearing"),
  enhanceInsertMode = normalizeInsertMode(prefs.getString("enhance_insert_mode", "clear_and_insert"), "clear_and_insert"),
  showPreview = prefs.getBoolean("show_preview", false),
  provideContextForAI = prefs.getBoolean("provide_context_for_ai", false),
  announceTTS = prefs.getBoolean("announce_tts", true),
  ttsSpeechRate = tonumber(prefs.getString("tts_speech_rate", "1.0")) or 1.0,
  ttsPitch = tonumber(prefs.getString("tts_pitch", "1.0")) or 1.0,
  includeApiKeysInBackup = prefs.getBoolean("include_api_keys_in_backup", true),
  useCustomAPI = prefs.getBoolean("use_custom_api", false),
  customBaseUrl = prefs.getString("custom_base_url", ""),
  customApiKey = prefs.getString("custom_api_key", prefs.getString("custom_gemini_api", "")),
  customModel = prefs.getString("custom_model", "gpt-4o-mini"),
  customFallbackBaseUrl = prefs.getString("custom_fallback_base_url", ""),
  customFallbackApiKey = prefs.getString("custom_fallback_api_key", ""),
  customFallbackModel = prefs.getString("custom_fallback_model", "gpt-4o-mini"),
  fallbackToDefaultAI = prefs.getBoolean("fallback_to_default_ai", true),
  currentUILang = prefs.getString("selected_ui_language", "English"),
  openingConfiguration = prefs.getString("opening_configuration", "text_box_not_available"),
  playSettingsSound = prefs.getBoolean("play_settings_sound", true),
  customActionMenuJson = prefs.getString("custom_action_menu_json", ""),
  autoCheckUpdates = prefs.getBoolean("auto_check_updates", true),
  autoCopyWhenTextBoxUnavailable = prefs.getBoolean("auto_copy_when_textbox_unavailable", false),
  customAiPersona = prefs.getString("custom_ai_persona", ""),
  voiceSnippetsJson = prefs.getString("voice_snippets_json", ""),
  dictationStatsJson = prefs.getString("dictation_stats_json", ""),
  includeHistoryInBackup = prefs.getBoolean("include_history_in_backup", false),
  privacyShield = prefs.getBoolean("privacy_shield", false),
  shortReplyVerbatim = prefs.getBoolean("short_reply_verbatim", false),
  multilingualPreserve = prefs.getBoolean("multilingual_preserve", false),
  welcomeCompleted = prefs.getBoolean("welcome_completed", false),
}

local oc = settings.openingConfiguration
if oc:find(",") or oc == "apply_for_all" or oc == "always_show_options_menu" then
  settings.openingConfiguration = "text_box_not_available"
  save("opening_configuration", settings.openingConfiguration)
end

local wordDict = {}
local ttsEngine = nil
local sensorManager = nil
local proxSensor = nil
local proxListener = nil
local wakeLock = nil
translationStrings = {}
maxRecentLanguages = 20
recentLanguages = {}

local settingsMainDlg = nil
local actionPickerDlg = nil
local subSettingsDlg = nil
local resetConfirmDlg = nil
local openingConfigDlg = nil
local customApiDlg = nil
local contextInputDlg = nil
local backupDlg = nil
local addWordDlg = nil
local wordDictDlg = nil
local clearWordsConfirmDlg = nil
local deleteWordConfirmDlg = nil
local wordActionDlg = nil
local emojiDlg = nil
local actionMenuDlg = nil
snippetsDlg = nil
snippetAddDlg = nil
snippetActionDlg = nil
snippetClearDlg = nil
personaDlg = nil
statsDlg = nil
presetQuickDlg = nil
local insertModeDlg = nil
local previewDlg = nil

local function releaseWakeLockSafe()
  pcall(function()
    if wakeLock and wakeLock.isHeld and wakeLock.isHeld() then
      wakeLock.release()
    end
  end)
end

local function loadTranslationStrings()
reloadTranslationStrings = loadTranslationStrings
  local transDir = pluginDir .. "Translation strings/"
  local uiName = tostring(settings.currentUILang or "English")
  if uiName == "pigeon (nigeria)" then
    uiName = "Pigeon (nigeria)"
    settings.currentUILang = uiName
  end
  local okLoad, tableData = pcall(function()
    return assert(loadfile(transDir .. uiName .. ".lua"))()
  end)
  if okLoad and type(tableData) == "table" then
    translationStrings = tableData
  else
    translationStrings = {}
  end
end

loadTranslationStrings()
reloadTranslationStrings = loadTranslationStrings

function stripMarkdownSymbols(text)
  if not text or text == "" then
    return ""
  end
  local out = tostring(text)
  out = out:gsub("```[%w_%-]*[ \t]*\n?", "")
  out = out:gsub("```", "")
  out = out:gsub("`([^`\n]+)`", "%1")
  out = out:gsub("`", "")
  out = out:gsub("^#+[ \t]+", ""):gsub("\n#+[ \t]+", "\n")
  out = out:gsub("^[ \t]*%*[ \t]+", ""):gsub("\n[ \t]*%*[ \t]+", "\n")
  out = out:gsub("__(.-)__", "%1")
  out = out:gsub("~~(.-)~~", "%1")
  out = out:gsub("%*", "")
  return trim(out)
end

languageCodes = dofile(pluginDir .. "lang.lua")
dofile(pluginDir .. "c_w_a.lua")
dofile(pluginDir .. "l_l.lua")
dofile(pluginDir .. "devs.lua")
dofile(pluginDir .. "text_styles.lua")
dofile(pluginDir .. "app_rules.lua")
dofile(pluginDir .. "history.lua")
dofile(pluginDir .. "updater.lua")
dofile(pluginDir .. "help.lua")

settings.selectedMode = normalizeTextStyle(settings.selectedMode)
settings.rewriteDepth = normalizeRewriteDepth(settings.rewriteDepth)

function initWakeLock()
  pcall(function()
    if not wakeLock then
      local pm = context.getSystemService(Context.POWER_SERVICE)
      if pm then
        wakeLock = pm.newWakeLock(PowerManager.SCREEN_BRIGHT_WAKE_LOCK, "SpeechRecognition")
      end
    end
  end)
end

local function acquireWakeLockSafe()
  initWakeLock()
  pcall(function()
    if wakeLock and wakeLock.isHeld and not wakeLock.isHeld() then
      wakeLock.acquire()
    end
  end)
end

function setUILanguage(arg)
  settings.currentUILang = arg
  loadTranslationStrings()
reloadTranslationStrings = loadTranslationStrings
  save("selected_ui_language", arg)
end

local function initProximitySensor()
  pcall(function()
    if not sensorManager then
      sensorManager = context.getSystemService(Context.SENSOR_SERVICE)
      if sensorManager then
        proxSensor = sensorManager.getDefaultSensor(Sensor.TYPE_PROXIMITY)
      end
      if proxSensor then
        proxListener = luajava.createProxy("android.hardware.SensorEventListener", {
          onSensorChanged = function(arg)
            pcall(function()
              if arg.sensor.getType() == Sensor.TYPE_PROXIMITY and arg.values[0] < proxSensor.getMaximumRange() and ttsEngine then
                ttsEngine.stop()
              end
            end)
          end,
          onAccuracyChanged = function(_, _)
          end,
        })
      end
    end
  end)
end

function updateTTS()
  if ttsEngine then
    local langName = (settings.translateText and settings.selectedTargetLanguage) or settings.selectedLanguage
    local code = languageCodes[langName]
    if code then
      local lang, country = code:match("([^-]+)-?([^-]*)")
      local loc = (country and country ~= "") and Locale(lang, country) or Locale(lang)
      ttsEngine.setLanguage(loc)
    end
    pcall(function()
      ttsEngine.setSpeechRate(tonumber(settings.ttsSpeechRate) or 1.0)
      ttsEngine.setPitch(tonumber(settings.ttsPitch) or 1.0)
    end)
  end
end

local ttsReady = false

local function initTTS()
  if not ttsEngine then
    ttsReady = false
    ttsEngine = TextToSpeech(context, luajava.createProxy("android.speech.tts.TextToSpeech$OnInitListener", {
      onInit = function(status)
        if status == TextToSpeech.SUCCESS then
          ttsReady = true
          updateTTS()
        end
      end,
    }))
  end
  initProximitySensor()
end

function speakText(msg)
  if settings.announceTTS and ttsEngine and msg and msg ~= "" then
    pcall(function()
      if sensorManager and proxSensor and proxListener then
        sensorManager.registerListener(proxListener, proxSensor, SensorManager.SENSOR_DELAY_NORMAL)
      end
      ttsEngine.speak(tostring(msg), TextToSpeech.QUEUE_FLUSH, nil)
    end)
  end
end

local function unregisterProximitySensor()
  if sensorManager and proxListener then
    sensorManager.unregisterListener(proxListener)
  end
end

function toggleConfiguredTTSSpeak(msg)
  local txt = trim(tostring(msg or ""))
  if txt == "" then
    return "empty"
  end
  local wasSpeaking = false
  pcall(function()
    if ttsEngine and ttsEngine.isSpeaking and ttsEngine.isSpeaking() then
      ttsEngine.stop()
      unregisterProximitySensor()
      wasSpeaking = true
    end
  end)
  if wasSpeaking then
    return "stopped"
  end
  initTTS()
  local spokeOk = false
  if ttsEngine and ttsReady then
    spokeOk = pcall(function()
      updateTTS()
      if sensorManager and proxSensor and proxListener then
        sensorManager.registerListener(proxListener, proxSensor, SensorManager.SENSOR_DELAY_NORMAL)
      end
      ttsEngine.speak(txt, TextToSpeech.QUEUE_FLUSH, nil)
    end)
  end
  if not spokeOk then
    service.speak(txt)
  end
  return "speaking"
end

function getActiveAIModelName()
  if settings.useCustomAPI then
    local m = trim(settings.customModel or "")
    return (m ~= "" and m) or "gpt-4o-mini"
  end
  return normalizeDefaultAIModel(settings.selectedModel)
end

function extractUnifiedReply(bodyStr, fallbackModel)
  local raw = trim(bodyStr or "")
  if raw == "" then
    return nil, nil, "Empty response from AI server"
  end
  if raw:find("data:%s*") then
    local chunks = {}
    local sseModel = nil
    local sseErr = nil
    for line in raw:gmatch("[^\r\n]+") do
      local dataPart = line:match("^data:%s*(.+)$")
      if dataPart and dataPart ~= "[DONE]" then
        local okChunk, decChunk = pcall(cjson.decode, dataPart)
        if okChunk and type(decChunk) == "table" then
          if decChunk.status == "error" or decChunk.error ~= nil then
            local em = (type(decChunk.error) == "table" and decChunk.error.message) or decChunk.error or decChunk.message or "Server error"
            sseErr = tostring(em)
          end
          if type(decChunk.model) == "string" and trim(decChunk.model) ~= "" then
            sseModel = trim(decChunk.model)
          elseif type(decChunk.modelVersion) == "string" and trim(decChunk.modelVersion) ~= "" then
            sseModel = trim(decChunk.modelVersion)
          end
          if decChunk.choices and decChunk.choices[1] then
            local ch = decChunk.choices[1]
            local delta = ch.delta and ch.delta.content
            local msgc = ch.message and ch.message.content
            if delta and tostring(delta) ~= "" then
              table.insert(chunks, tostring(delta))
            elseif msgc and tostring(msgc) ~= "" then
              table.insert(chunks, tostring(msgc))
            end
          elseif decChunk.candidates and decChunk.candidates[1] and decChunk.candidates[1].content and decChunk.candidates[1].content.parts then
            for _, p in ipairs(decChunk.candidates[1].content.parts) do
              if type(p) == "table" and p.text then
                table.insert(chunks, tostring(p.text))
              end
            end
          elseif type(decChunk.response) == "string" and decChunk.response ~= "" then
            table.insert(chunks, decChunk.response)
          elseif type(decChunk.reply) == "string" and decChunk.reply ~= "" then
            table.insert(chunks, decChunk.reply)
          end
        end
      end
    end
    local joined = trim(table.concat(chunks))
    if joined ~= "" then
      return joined, (sseModel or fallbackModel), nil
    elseif sseErr then
      return nil, nil, sseErr
    end
  end
  local okDec, dec = pcall(cjson.decode, raw)
  if okDec and type(dec) == "table" then
    if dec.status == "error" or dec.error ~= nil then
      local em = ""
      if type(dec.error) == "table" then
        em = tostring(dec.error.message or dec.error.code or "API error")
      elseif dec.error ~= nil then
        em = tostring(dec.error)
      else
        em = tostring(dec.message or dec.msg or "API error")
      end
      return nil, nil, trim(em)
    end
    local replyingModel = fallbackModel
    if type(dec.model) == "string" and trim(dec.model) ~= "" then
      replyingModel = trim(dec.model)
    elseif type(dec.modelVersion) == "string" and trim(dec.modelVersion) ~= "" then
      replyingModel = trim(dec.modelVersion)
    end
    if dec.choices and dec.choices[1] then
      local ch = dec.choices[1]
      if ch.message and ch.message.content and trim(tostring(ch.message.content)) ~= "" then
        return trim(tostring(ch.message.content)), replyingModel, nil
      elseif ch.text and trim(tostring(ch.text)) ~= "" then
        return trim(tostring(ch.text)), replyingModel, nil
      end
    end
    if dec.candidates and dec.candidates[1] and dec.candidates[1].content and dec.candidates[1].content.parts and dec.candidates[1].content.parts[1] and dec.candidates[1].content.parts[1].text then
      return trim(tostring(dec.candidates[1].content.parts[1].text)), replyingModel, nil
    end
    if dec.content and type(dec.content) == "table" and dec.content[1] and dec.content[1].text then
      return trim(tostring(dec.content[1].text)), replyingModel, nil
    end
    if dec.response and trim(tostring(dec.response)) ~= "" then
      return trim(tostring(dec.response)), replyingModel, nil
    end
    if dec.reply and trim(tostring(dec.reply)) ~= "" then
      return trim(tostring(dec.reply)), replyingModel, nil
    end
    if dec.answer and trim(tostring(dec.answer)) ~= "" then
      return trim(tostring(dec.answer)), replyingModel, nil
    end
    if dec.available_models and dec.creator then
      return nil, nil, "Received status metadata instead of AI reply"
    end
    if dec.message and trim(tostring(dec.message)) ~= "" then
      return trim(tostring(dec.message)), replyingModel, nil
    end
    return nil, nil, "Unexpected empty JSON response from server"
  end
  if raw:find("^%s*<!?[dD][oO][cC][tT][yY][pP][eE]") or raw:find("^%s*<[hH][tT][mM][lL]") then
    return nil, nil, "Server returned HTML error page"
  end
  return raw, fallbackModel, nil
end

local DEFAULT_FAILOVER_ENDPOINTS = {
  {
    id = "apiaifree",
    url = "https://api.apiaifree.com/v1/chat/completions",
    model = "free-ai",
    kind = "openai",
  },
  {
    id = "pollinations_text",
    url = "https://text.pollinations.ai/",
    model = nil,
    kind = "pollinations_text",
  },
  {
    id = "pollinations_gen",
    url = "https://gen.pollinations.ai/v1/chat/completions",
    model = "openai",
    kind = "openai",
  },
}

local function wrapTimeoutCallbacks(timeoutMs, onSuccess, onError)
  local settled = false
  local guardTimer = nil
  local function stopTimer()
    if guardTimer then
      pcall(function() guardTimer.stop() end)
      guardTimer = nil
    end
  end
  if Ticker and timeoutMs and timeoutMs > 0 then
    pcall(function()
      guardTimer = Ticker()
      guardTimer.Period = timeoutMs
      guardTimer.onTick = function()
        stopTimer()
        if not settled then
          settled = true
          if onError then onError(408, "Request timed out") end
        end
      end
      guardTimer.start()
    end)
  end
  local safeSuccess = function(...)
    stopTimer()
    if settled then return end
    settled = true
    if onSuccess then onSuccess(...) end
  end
  local safeError = function(...)
    stopTimer()
    if settled then return end
    settled = true
    if onError then onError(...) end
  end
  return safeSuccess, safeError
end

local function buildResponseHandler(requestedModel, onSuccess, onError)
  return function(code, body)
    if code == 200 and body and trim(body) ~= "" then
      local txt, replyingModel, errMsg = extractUnifiedReply(body, requestedModel)
      if txt and txt ~= "" then
        onSuccess(txt, replyingModel or requestedModel)
        return
      end
      if onError then onError(code, errMsg or "Empty reply") end
      return
    end
    local _, _, errMsg = extractUnifiedReply(body or "", requestedModel)
    if onError then onError(code, errMsg or ("HTTP " .. tostring(code))) end
  end
end

function dispatchSingleCustomEndpoint(baseUrl, apiKey, modelName, promptText, onSuccess, onError)
  local url = trim(baseUrl or "")
  local key = trim(apiKey or "")
  local requestedModel = trim(modelName or "")
  if requestedModel == "" then
    requestedModel = "gpt-4o-mini"
  end
  if url:find("^[^:/]+%.") and not url:find("^https?://") then
    url = "https://" .. url
  end
  if url == "" then
    if onError then onError(0, "Base URL empty") end
    return
  end
  local safeSuccess, safeError = wrapTimeoutCallbacks(25000, onSuccess, onError)
  local handleResponse = buildResponseHandler(requestedModel, safeSuccess, safeError)
  local headers = { ["Content-Type"] = "application/json" }

  if url:find("generativelanguage%.googleapis%.com") or url:find(":generateContent") then
    local targetUrl = url
    if not targetUrl:find(":generateContent") then
      targetUrl = targetUrl:gsub("/+$", "") .. "/models/" .. requestedModel .. ":generateContent"
    end
    if key ~= "" and not targetUrl:find("key=") then
      local sep = targetUrl:find("?") and "&" or "?"
      targetUrl = targetUrl .. sep .. "key=" .. urlEncode(key)
    end
    local payload = cjson.encode({
      contents = { { parts = { { text = promptText } } } },
      generationConfig = { temperature = 0.2, maxOutputTokens = 4096 },
    })
    Http.post(targetUrl, payload, headers, handleResponse)
    return
  end

  if url:find("api%.anthropic%.com") or url:find("/v1/messages$") or url:find("/messages$") then
    local targetUrl = url:gsub("/+$", "")
    if not targetUrl:find("/messages$") then
      if targetUrl:find("/v1$") then
        targetUrl = targetUrl .. "/messages"
      else
        targetUrl = targetUrl .. "/v1/messages"
      end
    end
    if key ~= "" then
      headers["x-api-key"] = key
    end
    headers["anthropic-version"] = "2023-06-01"
    local payload = cjson.encode({
      model = requestedModel,
      max_tokens = 4096,
      messages = { { role = "user", content = promptText } },
    })
    Http.post(targetUrl, payload, headers, handleResponse)
    return
  end

  if url:find("workers%.dev/?$") and not url:find("/v1") then
    local payload = cjson.encode({ model = requestedModel, chat = promptText })
    if key ~= "" then headers["Authorization"] = "Bearer " .. key end
    Http.post(url, payload, headers, handleResponse)
    return
  end

  local targetUrl = url:gsub("/+$", "")
  if not targetUrl:find("/chat/completions$") then
    targetUrl = targetUrl .. "/chat/completions"
  end
  if key ~= "" then
    headers["Authorization"] = "Bearer " .. key
  end
  local payload = cjson.encode({
    model = requestedModel,
    messages = { { role = "user", content = promptText } },
    temperature = 0.3,
  })
  Http.post(targetUrl, payload, headers, handleResponse)
end

local function getDefaultFailoverChain(selectedModeName)
  local m = normalizeDefaultAIModel(selectedModeName)
  if m == "Quick Dictate Pro (Smart)" then
    return {
      DEFAULT_FAILOVER_ENDPOINTS[2],
      DEFAULT_FAILOVER_ENDPOINTS[3],
      DEFAULT_FAILOVER_ENDPOINTS[1],
    }
  end
  return {
    DEFAULT_FAILOVER_ENDPOINTS[1],
    DEFAULT_FAILOVER_ENDPOINTS[2],
    DEFAULT_FAILOVER_ENDPOINTS[3],
  }
end

function dispatchDefaultFailover(selectedModeName, promptText, onSuccess, onError, displayLabelOverride)
  local activeLabel = displayLabelOverride or normalizeDefaultAIModel(selectedModeName)
  local chain = getDefaultFailoverChain(selectedModeName)
  local lastCode, lastErr = 0, "All default AI endpoints failed"

  local function tryIndex(idx)
    if idx > #chain then
      if onError then onError(lastCode, lastErr) end
      return
    end
    local ep = chain[idx]
    local headers = { ["Content-Type"] = "application/json" }
    local payloadTbl = {
      messages = { { role = "user", content = promptText } },
      temperature = 0.3,
    }
    if ep.model then
      payloadTbl.model = ep.model
    end
    local payload = cjson.encode(payloadTbl)

    local safeSuccess, safeFail = wrapTimeoutCallbacks(22000, onSuccess, function(code, errMsg)
      lastCode = code or 0
      lastErr = errMsg or ("HTTP " .. tostring(code))
      tryIndex(idx + 1)
    end)

    local function handleNode(code, body)
      if code == 200 and body and trim(body) ~= "" then
        local txt, _, errMsg = extractUnifiedReply(body, activeLabel)
        if txt and txt ~= "" then
          safeSuccess(txt, activeLabel)
          return
        end
        safeFail(code, errMsg or "Empty reply")
        return
      end
      local _, _, errMsg = extractUnifiedReply(body or "", activeLabel)
      safeFail(code, errMsg or ("HTTP " .. tostring(code)))
    end

    Http.post(ep.url, payload, headers, function(code, body)
      if code == 200 and body and trim(body) ~= "" then
        local txt = extractUnifiedReply(body, activeLabel)
        if txt and txt ~= "" then
          safeSuccess(txt, activeLabel)
          return
        end
      end
      if ep.kind == "pollinations_text" and #tostring(promptText or "") <= 1200 then
        local getUrl = "https://text.pollinations.ai/" .. urlEncode(promptText)
        Http.get(getUrl, function(gCode, gBody)
          handleNode(gCode, gBody)
        end)
      else
        handleNode(code, body)
      end
    end)
  end

  tryIndex(1)
end

function dispatchAIRequest(useCustom, baseUrl, apiKey, modelName, promptText, onSuccess, onError)
  if useCustom then
    dispatchSingleCustomEndpoint(baseUrl, apiKey, modelName, promptText, onSuccess, function(primaryCode, primaryErr)
      local fbUrl = trim(settings.customFallbackBaseUrl or "")
      if fbUrl ~= "" then
        dispatchSingleCustomEndpoint(fbUrl, settings.customFallbackApiKey, settings.customFallbackModel, promptText, onSuccess, function(secCode, secErr)
          if settings.fallbackToDefaultAI ~= false then
            dispatchDefaultFailover(settings.selectedModel, promptText, onSuccess, onError, DEFAULT_PROVIDER_NAME .. " (Fallback)")
          else
            if onError then onError(secCode or primaryCode, secErr or primaryErr) end
          end
        end)
      elseif settings.fallbackToDefaultAI ~= false then
        dispatchDefaultFailover(settings.selectedModel, promptText, onSuccess, onError, DEFAULT_PROVIDER_NAME .. " (Fallback)")
      else
        if onError then onError(primaryCode, primaryErr) end
      end
    end)
    return
  end

  dispatchDefaultFailover(modelName or settings.selectedModel, promptText, onSuccess, onError)
end

function requestUnifiedAI(promptText, onSuccess, onError)
  if settings.useCustomAPI then
    dispatchAIRequest(true, settings.customBaseUrl, settings.customApiKey, settings.customModel, promptText, onSuccess, onError)
  else
    dispatchAIRequest(false, "", "", settings.selectedModel, promptText, onSuccess, onError)
  end
end

aiHealthDlg = nil

function refreshDefaultAIModels(onDone)
  local models = getAIModelOptions()
  local total = #DEFAULT_FAILOVER_ENDPOINTS
  local pending = total
  local healthy = 0
  local reported = false
  local details = {}
  if pending == 0 then
    if onDone then onDone(true, models, DEFAULT_PROVIDER_NAME, 0, 0, details) end
    return
  end
  local guardTimer = nil
  if Ticker then
    pcall(function()
      guardTimer = Ticker()
      guardTimer.Period = 15000
      guardTimer.onTick = function()
        pcall(function() guardTimer.stop() end)
        if not reported then
          reported = true
          if onDone then onDone(healthy > 0, models, DEFAULT_PROVIDER_NAME, healthy, total, details) end
        end
      end
      guardTimer.start()
    end)
  end

  local function recordResult(idx, epName, isOk, elapsedMs, statusCode, errMsg)
    if reported then return end
    details[idx] = {
      name = epName,
      ok = (isOk == true),
      latencyMs = math.max(1, math.floor(elapsedMs or 0)),
      code = tonumber(statusCode) or 0,
      error = tostring(errMsg or ""),
    }
    if isOk then healthy = healthy + 1 end
    pending = pending - 1
    if pending == 0 and not reported then
      reported = true
      if guardTimer then pcall(function() guardTimer.stop() end) end
      if onDone then
        onDone(healthy > 0, models, DEFAULT_PROVIDER_NAME, healthy, total, details)
      end
    end
  end

  for idx, ep in ipairs(DEFAULT_FAILOVER_ENDPOINTS) do
    local t0 = os.clock()
    local payloadTbl = {
      messages = { { role = "user", content = "OK" } },
    }
    if ep.model then
      payloadTbl.model = ep.model
    end
    local payload = cjson.encode(payloadTbl)
    Http.post(ep.url, payload, { ["Content-Type"] = "application/json" }, function(code, body)
      if reported then return end
      local ms = (os.clock() - t0) * 1000
      if code == 200 and body and trim(body) ~= "" then
        local txt, _, errMsg = extractUnifiedReply(body, DEFAULT_PROVIDER_NAME)
        if txt and txt ~= "" then
          recordResult(idx, ep.id, true, ms, code, "")
          return
        end
      end
      if ep.kind == "pollinations_text" then
        Http.get("https://text.pollinations.ai/OK", function(gCode, gBody)
          if reported then return end
          local gms = (os.clock() - t0) * 1000
          if gCode == 200 and gBody and trim(gBody) ~= "" then
            local gTxt, _, gErr = extractUnifiedReply(gBody, DEFAULT_PROVIDER_NAME)
            if gTxt and gTxt ~= "" then
              recordResult(idx, ep.id, true, gms, gCode, "")
              return
            end
            recordResult(idx, ep.id, false, gms, gCode, gErr or "Empty reply")
            return
          end
          recordResult(idx, ep.id, false, gms, gCode, "HTTP " .. tostring(gCode))
        end)
      else
        recordResult(idx, ep.id, false, ms, code, "HTTP " .. tostring(code))
      end
    end)
  end
end

function showAIHealthDialog(details)
  if aiHealthDlg then
    pcall(function() aiHealthDlg.dismiss() end)
    aiHealthDlg = nil
  end
  local rows = {}
  local epLabels = {
    apiaifree = "Primary Endpoint (apiaifree)",
    pollinations_text = "Secondary Failover (pollinations-text)",
    pollinations_gen = "Tertiary Failover (pollinations-gen)",
  }
  local okCount = 0
  local list = (type(details) == "table" and details) or {}
  for idx, ep in ipairs(DEFAULT_FAILOVER_ENDPOINTS) do
    local d = list[idx]
    local label = epLabels[ep.id] or ep.id
    if d and d.ok then
      okCount = okCount + 1
      table.insert(rows, label .. ": " .. t("Online") .. " (" .. tostring(d.latencyMs or 0) .. " ms)")
    elseif d then
      table.insert(rows, label .. ": " .. t("Unavailable") .. " (" .. tostring(d.error ~= "" and d.error or ("HTTP " .. tostring(d.code or 0))) .. ")")
    else
      table.insert(rows, label .. ": " .. t("Timed out"))
    end
  end
  if settings.useCustomAPI then
    local cu = trim(settings.customBaseUrl or "")
    local cm = trim(settings.customModel or "gpt-4o-mini")
    table.insert(rows, "")
    table.insert(rows, t("Custom API") .. ": " .. (cu ~= "" and (cu .. " (" .. cm .. ")") or t("Not configured")))
  end
  local summaryText = table.concat(rows, "\n")
  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "16dp",
      {
        TextView,
        text = t("Quick Dictate Pro") .. " (" .. tostring(okCount) .. "/" .. tostring(#DEFAULT_FAILOVER_ENDPOINTS) .. ")",
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 15,
        paddingBottom = "8dp",
      },
      {
        TextView,
        id = "ai_health_status_text",
        text = summaryText,
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        padding = "12dp",
        textSize = 13,
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "12dp",
        btn(t("Speak"), "#D97706", function()
          vibrate()
          service.speak(summaryText)
        end, 1),
        btn(t("Retest"), "#0284C7", function()
          vibrate()
          service.speak(t("Checking AI availability..."))
          refreshDefaultAIModels(function(ok, _, provName, hCnt, tCnt, newDetails)
            if ok then
              service.speak(t("Quick Dictate Pro ready") .. " (" .. tostring(hCnt) .. "/" .. tostring(tCnt) .. ")")
            else
              service.speak(t("Could not reach AI servers") .. " (" .. tostring(provName) .. ")")
            end
            showAIHealthDialog(newDetails)
          end)
        end, 1),
        btn(t("Back"), "#475569", function()
          vibrate()
          if aiHealthDlg then pcall(function() aiHealthDlg.dismiss() end); aiHealthDlg = nil end
        end, 1),
      },
    },
  }
  aiHealthDlg = dlgCreate(t("AI Connection Status"), layout)
end

function filterAIResponse(arg)
  if not arg or arg == "" then
    return arg
  end
  for _, pattern in ipairs({
    "^[Hh]ere is the enhanced text:?%s*",
    "^[Hh]ere's the enhanced text:?%s*",
    "^[Hh]ere is the refined text:?%s*",
    "^[Hh]ere's the refined text:?%s*",
    "^[Hh]ere is the polished text:?%s*",
    "^[Hh]ere's the polished text:?%s*",
    "^[Hh]ere is the improved text:?%s*",
    "^[Hh]ere's the improved text:?%s*",
    "^[Hh]ere is the corrected text:?%s*",
    "^[Hh]ere's the corrected text:?%s*",
    "^[Hh]ere is the optimized text:?%s*",
    "^[Hh]ere's the optimized text:?%s*",
    "^[Hh]ere is the refined text with accurate grammar and punctuation:?%s*",
    "^[Hh]ere's the refined text with accurate grammar and punctuation:?%s*",
    "^[Hh]ere is the enhanced text with correct grammar:?%s*",
    "^[Hh]ere's the enhanced text with correct grammar:?%s*",
    "^[Pp]rocessed text:?%s*",
    "^[Rr]efined text:?%s*",
    "^[Pp]olished text:?%s*",
    "^[Ii]mproved text:?%s*",
    "^[Ee]nhanced text:?%s*",
    "^[Cc]orrected text:?%s*",
    "^[Oo]ptimized text:?%s*",
    "^[Tt]he enhanced text is:?%s*",
    "^[Tt]he refined text is:?%s*",
    "^[Tt]he polished text is:?%s*",
    "^[Tt]he improved text is:?%s*",
    "^[Tt]he corrected text is:?%s*",
    "^[Rr]esult:?%s*",
    "^[Oo]utput:?%s*",
    "^[Ff]inal text:?%s*",
    "^[Ff]inal result:?%s*",
    "^[Tt]ranslated text:?%s*",
    "^[Tt]he translation is:?%s*",
    "^[Tt]ranslation:?%s*",
    "^[Cc]orrection:?%s*",
    "^[Ee]nhancement:?%s*",
    "^[Rr]efinement:?%s*",
  }) do
    arg = arg:gsub(pattern, "")
  end
  return stripMarkdownSymbols(arg)
end

function extractEmojis(arg)
  if not arg then
    return {}
  end
  local emojis = {}
  local idx = 1
  local len = #arg
  while idx <= len do
    local b = arg:byte(idx)
    if b then
      if 240 <= b and b <= 244 then
        local chunk = arg:sub(idx, idx + 3)
        if #chunk == 4 then
          table.insert(emojis, chunk)
          idx = idx + 4
        else
          idx = idx + 1
        end
      elseif 226 <= b and b <= 239 then
        local chunk = arg:sub(idx, idx + 2)
        if #chunk == 3 then
          local b2, b3 = arg:byte(idx + 1), arg:byte(idx + 2)
          if b2 and b3 and 128 <= b2 and b2 <= 191 and 128 <= b3 and b3 <= 191 then
            table.insert(emojis, chunk)
          end
        end
        idx = idx + 3
      else
        idx = idx + 1
      end
    else
      idx = idx + 1
    end
  end
  return emojis
end

function showEmojiSelectionDialog(inputText, extra, onDone)
  local found = extractEmojis(inputText)
  if #found == 0 then
    onDone(inputText)
    return
  end
  local uniqueEmojis = {}
  local seen = {}
  for _, em in ipairs(found) do
    if not seen[em] then
      table.insert(uniqueEmojis, em)
      seen[em] = true
    end
  end
  if #uniqueEmojis == 0 then
    onDone(inputText)
    return
  end

  emojiDlg = dlgCreate(t("Emoji Selection"), {
    RelativeLayout,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "20dp",
    backgroundColor = "#1A237E",
    {
      ListView,
      id = "emoji_listview",
      layout_width = "fill",
      layout_height = "250dp",
      backgroundColor = "#FFFFFF",
      layout_centerInParent = "true",
      layout_marginBottom = "80dp",
    },
    {
      LinearLayout,
      id = "button_layout",
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_alignParentBottom = "true",
      btn(t("Apply Selected"), "#2196F3", function()
        vibrate()
        local combined = extra
        local checked = emoji_listview.getCheckedItemPositions()
        if checked then
          for i = 0, #uniqueEmojis - 1 do
            if checked.get(i) then
              combined = combined .. " " .. uniqueEmojis[i + 1]
            end
          end
        end
        if emojiDlg then
          pcall(function() emojiDlg.dismiss() end)
          emojiDlg = nil
        end
        onDone(combined)
      end, 1),
      btn(t("Keep All"), "#4CAF50", function()
        vibrate()
        if emojiDlg then
          pcall(function() emojiDlg.dismiss() end)
          emojiDlg = nil
        end
        onDone(inputText)
      end, 1),
      btn(t("Remove All"), "#F44336", function()
        vibrate()
        if emojiDlg then
          pcall(function() emojiDlg.dismiss() end)
          emojiDlg = nil
        end
        onDone(extra)
      end, 1),
    },
  })
  pcall(function()
    if emojiDlg and emojiDlg.setOnDismissListener then
      emojiDlg.setOnDismissListener({
        onDismiss = function()
          releaseWakeLockSafe()
        end,
      })
    end
  end)
  emoji_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_multiple_choice, uniqueEmojis))
  emoji_listview.setChoiceMode(ListView.CHOICE_MODE_MULTIPLE)
  for i = 0, #uniqueEmojis - 1 do
    emoji_listview.setItemChecked(i, true)
  end
end

function countPreviewWordsAndChars(str)
  local textStr = tostring(str or "")
  local trimmed = trim(textStr)
  local words = 0
  if trimmed ~= "" then
    for _ in trimmed:gmatch("%S+") do
      words = words + 1
    end
  end
  local chars = 0
  if utf8 and utf8.len then
    local okU, uLen = pcall(utf8.len, textStr)
    if okU and type(uLen) == "number" then
      chars = uLen
    end
  end
  if chars == 0 and textStr ~= "" then
    local _, cpCount = textStr:gsub("[^\128-\191]", "")
    chars = cpCount
  end
  return words, chars
end

local function formatPreviewStatsLine(str)
  local w, c = countPreviewWordsAndChars(str)
  return t("Words") .. ": " .. tostring(w) .. "   " .. t("Characters") .. ": " .. tostring(c)
end

local function resolveClearBeforeInsert(isTextBoxEnhance, explicitClearFirst)
  if explicitClearFirst ~= nil then
    return explicitClearFirst == true
  end
  if isTextBoxEnhance then
    return settings.enhanceInsertMode ~= "insert_without_clearing"
  end
  return settings.voiceInsertMode == "clear_and_insert"
end

function deliverOutputText(targetNode, outputText, clearFirst)
  local inserted = false
  local function tryInsert(nodeCandidate)
    if not nodeCandidate then
      return false
    end
    local okIns = pcall(function()
      if clearFirst then
        service.clear(nodeCandidate)
      end
      service.insert(nodeCandidate, outputText)
    end)
    return okIns == true
  end
  inserted = tryInsert(targetNode)
  if not inserted then
    inserted = tryInsert(getEditTextSafe())
  end
  if not inserted then
    if settings.autoCopyWhenTextBoxUnavailable or settings.copyToClipboard then
      pcall(function() service.copy(outputText) end)
      service.speak(t("Text copied to clipboard because text box is not available"))
      speakText(outputText)
    else
      service.speak(t("Text box is not available on the screen."))
      speakText(outputText)
    end
    return false
  end
  if settings.copyToClipboard then
    pcall(function() service.copy(outputText) end)
  end
  return true
end

local function recordLastUndoState(rawTxt, outTxt)
  local o = trim(tostring(outTxt or ""))
  if o ~= "" then
    lastDictationUndoState = {
      rawText = trim(tostring(rawTxt or "")) ~= "" and tostring(rawTxt) or o,
      outputText = tostring(outTxt),
    }
  end
end

local function commitDeliveredText(targetNode, finalText, rawOriginal, styleId, didTranslate, clearFirst, opts, speakAfterInsert, usedAI)
  opts = opts or {}
  if type(recordDictationHistory) == "function" then
    pcall(recordDictationHistory, rawOriginal, finalText, styleId, didTranslate)
  end
  if type(recordDictationStats) == "function" then
    pcall(recordDictationStats, finalText, usedAI == true, styleId, opts.clipboardOnly and "clipboard" or "voice")
  end
  if opts.clipboardOnly then
    pcall(function() service.copy(finalText) end)
    recordLastUndoState(rawOriginal, finalText)
    if speakAfterInsert ~= false then
      service.speak(t("Clipboard updated") .. ": " .. finalText)
    end
  elseif deliverOutputText(targetNode, finalText, clearFirst) then
    recordLastUndoState(rawOriginal, finalText)
    if speakAfterInsert ~= false then
      speakText(finalText)
    end
  else
    recordLastUndoState(rawOriginal, finalText)
  end
  releaseWakeLockSafe()
end

function showTranscriptionPreviewDialog(initialText, targetNode, clearFirst, meta)
  meta = meta or {}
  if previewDlg then
    pcall(function() previewDlg.dismiss() end)
    previewDlg = nil
  end
  local previewText = tostring(initialText or "")
  local rawForHist = meta.rawText or previewText
  local styleUsed = meta.styleId or settings.selectedMode or "normal"
  local didTranslate = (meta.translated == true)
  local usedAI = (meta.usedAI == true)
  local isPreviewClosed = false
  local transformSeq = 0
  local transformUndoStack = {}

  local function updatePreviewWidgets(newText)
    pcall(function()
      if preview_edit_input and preview_edit_input.setText then
        preview_edit_input.setText(newText)
      end
      if preview_stats_text and preview_stats_text.setText then
        preview_stats_text.setText(formatPreviewStatsLine(newText))
      end
    end)
  end

  local function runInPreviewTransform(transformType, styleOverrideId)
    local curTxt = trim((preview_edit_input and tostring(preview_edit_input.getText() or "")) or previewText)
    if curTxt == "" then
      service.speak(t("Error! No text to enhance."))
      return
    end
    if isDeviceOffline() then
      service.speak(t("Speech error: Network error"))
      return
    end
    table.insert(transformUndoStack, curTxt)
    transformSeq = transformSeq + 1
    local mySeq = transformSeq
    local maskMap = nil
    local textForAI = curTxt
    if settings.privacyShield and type(maskSensitiveText) == "function" then
      textForAI, maskMap = maskSensitiveText(curTxt)
    end
    local personaRule = (type(getGlobalAIPersonaInstruction) == "function" and getGlobalAIPersonaInstruction()) or ""
    local noMd = "Use plain text ONLY. NEVER use Markdown formatting, asterisks (*), double asterisks (**), hashtags (#), bullet points, or backticks.\n"
    local promptText
    if transformType == "shorten" then
      service.speak(t("Shortening text..."))
      promptText = personaRule
        .. "Rewrite the following text to be significantly shorter and more concise while preserving key meaning in the same language.\n"
        .. noMd
        .. "Output ONLY the shortened text without introductions or commentary.\n\nText:\n"
        .. textForAI
    elseif transformType == "style" then
      local sId = normalizeTextStyle(styleOverrideId or "normal")
      local styleInstr = getTextStyleInstruction(sId)
      local multiRule = (type(getMultilingualPreserveInstruction) == "function" and getMultilingualPreserveInstruction(false)) or ""
      service.speak(t("Enhancing text..."))
      promptText = personaRule
        .. styleInstr
        .. multiRule
        .. noMd
        .. "Rewrite the following text in the requested style while keeping its core meaning and language. Output ONLY the final text without introductions.\n\nText:\n"
        .. textForAI
    else
      local tgtLang = settings.selectedTargetLanguage or "English (United States)"
      service.speak(t("Translating text..."))
      promptText = personaRule
        .. "Translate and refine the following text naturally into " .. tgtLang .. ".\n"
        .. noMd
        .. "Output ONLY the final translated text without introductions or commentary.\n\nText:\n"
        .. textForAI
    end
    requestUnifiedAI(promptText, function(replyText)
      if isPreviewClosed or mySeq ~= transformSeq then return end
      local cleaned = fixPunct(filterAIResponse(replyText) or "")
      if maskMap and type(unmaskSensitiveText) == "function" then
        cleaned = unmaskSensitiveText(cleaned, maskMap)
      end
      if trim(cleaned) ~= "" then
        previewText = cleaned
        usedAI = true
        if transformType == "translate" then
          didTranslate = true
        elseif transformType == "style" and styleOverrideId then
          styleUsed = normalizeTextStyle(styleOverrideId)
        end
        updatePreviewWidgets(cleaned)
        service.speak(cleaned)
      end
    end, function(code, errMsg)
      if isPreviewClosed or mySeq ~= transformSeq then return end
      local detail = trim(tostring(errMsg or ""))
      if detail ~= "" then
        service.speak(t("Error! Please try again.") .. " (" .. detail .. ")")
      else
        service.speak(t("Error! Please try again."))
      end
    end)
  end

  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "16dp",
      {
        TextView,
        text = t("Preview the transcribed text. You can edit it before inserting it into the text field."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#CBD5E1",
        textSize = 13,
        paddingBottom = "10dp",
      },
      {
        EditText,
        id = "preview_edit_input",
        text = previewText,
        layout_width = "fill",
        layout_height = "wrap_content",
        minLines = 4,
        maxLines = 10,
        singleLine = false,
        gravity = "top|left",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "12dp",
        textSize = 15,
      },
      {
        TextView,
        id = "preview_stats_text",
        text = formatPreviewStatsLine(previewText),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#94A3B8",
        textSize = 13,
        paddingTop = "8dp",
        paddingBottom = "8dp",
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        paddingBottom = "6dp",
        btn(t("Shorten"), "#7C3AED", function()
          vibrate()
          runInPreviewTransform("shorten")
        end, 1),
        btn(t("Translate"), "#0D9488", function()
          vibrate()
          runInPreviewTransform("translate")
        end, 1),
        btn(t("Style"), "#2563EB", function()
          vibrate()
          local prevGlobalStyle = settings.selectedMode
          showTextStyleDialog(function()
            local pickedStyle = settings.selectedMode
            settings.selectedMode = prevGlobalStyle
            save("selected_mode", prevGlobalStyle)
            runInPreviewTransform("style", pickedStyle)
          end)
        end, 1),
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        paddingBottom = "10dp",
        btn(t("Speak"), "#D97706", function()
          vibrate()
          local curTxt = trim((preview_edit_input and tostring(preview_edit_input.getText() or "")) or previewText)
          if curTxt == "" then
            service.speak(t("Error! No text to enhance."))
            return
          end
          toggleConfiguredTTSSpeak(curTxt)
        end, 1),
        btn(t("Undo Transform"), "#64748B", function()
          vibrate()
          local prevDraft = table.remove(transformUndoStack)
          if prevDraft then
            previewText = prevDraft
            updatePreviewWidgets(prevDraft)
            service.speak(t("Reverted"))
          else
            service.speak(t("Nothing to undo"))
          end
        end, 1),
        btn(t("Copy"), "#0284C7", function()
          vibrate()
          local edited = (preview_edit_input and tostring(preview_edit_input.getText() or "")) or previewText
          if trim(edited) == "" then
            service.speak(t("Error! No text to enhance."))
            return
          end
          isPreviewClosed = true
          transformSeq = transformSeq + 1
          if previewDlg then
            pcall(function() previewDlg.dismiss() end)
            previewDlg = nil
          end
          local copyMeta = {}
          for k, v in pairs(meta) do copyMeta[k] = v end
          copyMeta.clipboardOnly = true
          commitDeliveredText(targetNode, edited, rawForHist, styleUsed, didTranslate, clearFirst, copyMeta, true, usedAI)
        end, 1),
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        btn(t("INSERT TEXT"), "#16A34A", function()
          vibrate()
          local edited = (preview_edit_input and tostring(preview_edit_input.getText() or "")) or previewText
          if trim(edited) == "" then
            service.speak(t("Error! No text to enhance."))
            return
          end
          isPreviewClosed = true
          transformSeq = transformSeq + 1
          if previewDlg then
            pcall(function() previewDlg.dismiss() end)
            previewDlg = nil
          end
          local doInsert = function()
            commitDeliveredText(targetNode, edited, rawForHist, styleUsed, didTranslate, clearFirst, meta, true, usedAI)
            if type(meta.onAfterInsert) == "function" then
              meta.onAfterInsert()
            end
          end
          if type(task) == "function" then
            task(120, doInsert)
          else
            doInsert()
          end
        end, 1),
        btn(t("REDICTATE"), "#0284C7", function()
          vibrate()
          isPreviewClosed = true
          transformSeq = transformSeq + 1
          if previewDlg then
            pcall(function() previewDlg.dismiss() end)
            previewDlg = nil
          end
          releaseWakeLockSafe()
          local doRedictate = function()
            if type(meta.redictateFn) == "function" then
              meta.redictateFn()
            else
              startSpeechRecognition()
            end
          end
          if type(task) == "function" then
            task(140, doRedictate)
          else
            doRedictate()
          end
        end, 1),
        btn(t("CANCEL"), "#DC2626", function()
          vibrate()
          isPreviewClosed = true
          transformSeq = transformSeq + 1
          if previewDlg then
            pcall(function() previewDlg.dismiss() end)
            previewDlg = nil
          end
          releaseWakeLockSafe()
          service.speak(t("Cancelled"))
        end, 1),
      },
    },
  }

  previewDlg = dlgCreate(t("Transcription Preview"), layout)
  pcall(function()
    if previewDlg and previewDlg.setOnDismissListener then
      previewDlg.setOnDismissListener(luajava.createProxy("android.content.DialogInterface$OnDismissListener", {
        onDismiss = function()
          if not isPreviewClosed then
            isPreviewClosed = true
            transformSeq = transformSeq + 1
            releaseWakeLockSafe()
          end
        end,
      }))
    end
  end)
  pcall(function()
    if preview_edit_input and preview_edit_input.addTextChangedListener then
      preview_edit_input.addTextChangedListener({
        onTextChanged = function(seqText)
          if preview_stats_text and preview_stats_text.setText then
            preview_stats_text.setText(formatPreviewStatsLine(tostring(seqText or "")))
          end
        end,
      })
    end
  end)
end

local function finishAndDeliverText(targetNode, finalText, rawOriginal, styleId, didTranslate, clearFirst, opts, speakAfterInsert)
  opts = opts or {}
  if settings.showPreview and not opts.suppressPreview then
    showTranscriptionPreviewDialog(finalText, targetNode, clearFirst, {
      rawText = rawOriginal,
      styleId = styleId,
      translated = didTranslate,
      usedAI = (opts.usedAI == true),
      clipboardOnly = (opts.clipboardOnly == true),
      redictateFn = opts.redictateFn,
      onAfterInsert = opts.onAfterPreviewInsert,
    })
    return
  end
  commitDeliveredText(targetNode, finalText, rawOriginal, styleId, didTranslate, clearFirst, opts, speakAfterInsert, opts.usedAI == true)
end

function enhanceResult(arg, noProcess, meta)
  meta = meta or {}
  if not noProcess then
    arg = filterAIResponse(arg) or ""
    arg = fixPunct(arg)
    local ed = meta.targetNode or getEditTextSafe()
    local nl = prefs.getString("new_line_option", "nothing")
    if nl == "space" then
      arg = arg .. " "
    elseif nl == "new line" then
      arg = arg .. "\n"
    end
    local rawForHist = meta.rawText or arg
    local styleUsed = meta.styleId or settings.selectedMode
    local didTranslate = meta.translated == true

    if settings.selectiveEmojiMode and settings.addEmoji and settings.useAIMode then
      local emojis = extractEmojis(arg)
      if #emojis > 0 then
        local stripped = arg
        for _, em in ipairs(emojis) do
          stripped = stripped:gsub(em, "")
        end
        showEmojiSelectionDialog(arg, stripped:gsub("%s+", " "):gsub("^%s*(.-)%s*$", "%1"), function(finalText)
          finishAndDeliverText(ed, finalText, rawForHist, styleUsed, didTranslate, meta.clearFirst, meta, true)
        end)
        return
      end
    end

    finishAndDeliverText(ed, arg, rawForHist, styleUsed, didTranslate, meta.clearFirst, meta, true)
    return
  end
  speakText(arg)
  releaseWakeLockSafe()
end

local function replaceWholeTerms(arg, termMap)
  if not arg or arg == "" or type(termMap) ~= "table" then
    return arg
  end
  local keys = {}
  for srcTerm, replVal in pairs(termMap) do
    if trim(srcTerm) ~= "" and type(replVal) == "string" then
      table.insert(keys, srcTerm)
    end
  end
  if #keys == 0 then
    return arg
  end
  table.sort(keys, function(a, b) return #a > #b end)
  for _, srcTerm in ipairs(keys) do
    local replTerm = termMap[srcTerm]
    local lowerSrc = srcTerm:lower()
    local needLeftBoundary = srcTerm:sub(1, 1):match("[%w_]") ~= nil
    local needRightBoundary = srcTerm:sub(-1):match("[%w_]") ~= nil
    local lowerText = arg:lower()
    local pos = 1
    while true do
      local s, e = lowerText:find(lowerSrc, pos, true)
      if not s then
        break
      end
      local leftOk = (not needLeftBoundary) or (s == 1) or (arg:sub(s - 1, s - 1):match("[%w_]") == nil)
      local rightOk = (not needRightBoundary) or (e == #arg) or (arg:sub(e + 1, e + 1):match("[%w_]") == nil)
      if leftOk and rightOk then
        arg = arg:sub(1, s - 1) .. replTerm .. arg:sub(e + 1)
        lowerText = arg:lower()
        pos = s + #replTerm
      else
        pos = e + 1
      end
    end
  end
  return arg
end

function applyWordDictionary(arg)
  return replaceWholeTerms(arg, wordDict)
end

function applySpokenCommands(text)
  if not settings.spokenCommands or not text or text == "" then
    return text
  end
  local out = tostring(text)
  local function isBoundaryBefore(str, idx)
    if idx <= 1 then return true end
    local ch = str:sub(idx - 1, idx - 1)
    if ch:match("[%s%p]") then return true end
    for _, u in ipairs({ "।", "،", "؟", "。", "，", "！", "？", "、" }) do
      if idx - #u >= 1 and str:sub(idx - #u, idx - 1) == u then
        return true
      end
    end
    return false
  end
  local function isBoundaryAfter(str, idx)
    if idx >= #str then return true end
    local ch = str:sub(idx + 1, idx + 1)
    if ch:match("[%s%p]") then return true end
    for _, u in ipairs({ "।", "،", "؟", "。", "，", "！", "？", "、" }) do
      if str:sub(idx + 1, idx + #u) == u then
        return true
      end
    end
    return false
  end
  local rules = {
    -- English formatting commands
    { pat = "open parenthesis", repl = "(", isNewline = false, attachLeft = false, attachRight = true },
    { pat = "close parenthesis", repl = ")", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "exclamation point", repl = "!", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "exclamation mark", repl = "!", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "new paragraph", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "next paragraph", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "question mark", repl = "?", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "bullet point", repl = "\n- ", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "open quote", repl = "\"", isNewline = false, attachLeft = false, attachRight = true },
    { pat = "close quote", repl = "\"", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "full stop", repl = ".", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "semicolon", repl = ";", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "next line", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "new line", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "at sign", repl = "@", isNewline = false, attachLeft = true, attachRight = true },
    { pat = "hashtag", repl = "#", isNewline = false, attachLeft = false, attachRight = true },
    { pat = "period", repl = ".", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "hyphen", repl = "-", isNewline = false, attachLeft = true, attachRight = true },
    { pat = "comma", repl = ",", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "colon", repl = ":", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "slash", repl = "/", isNewline = false, attachLeft = true, attachRight = true },
    { pat = "dash", repl = " - ", isNewline = false, attachLeft = true, attachRight = true },
    -- Multilingual formatting commands (Nepali, Hindi, Spanish, Portuguese, Indonesian, Turkish, Russian, Arabic)
    { pat = "नयाँ अनुच्छेद", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "नयाँ हरफ", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "नयाँ लाइन", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "प्रश्नचिह्न", repl = "?", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "पूर्ण विराम", repl = ".", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "अल्पविराम", repl = ",", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "नया पैराग्राफ", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "नई लाइन", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "प्रश्न चिह्न", repl = "?", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "पूर्णविराम", repl = ".", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "signo de interrogación", repl = "?", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "nuevo párrafo", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "nueva línea", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "ponto final", repl = ".", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "novo parágrafo", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "nova linha", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "vírgula", repl = ",", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "paragraf baru", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "baris baru", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "tanda tanya", repl = "?", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "yeni paragraf", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "yeni satır", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "новая строка", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "новый абзац", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "вопросительный знак", repl = "?", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "فقرة جديدة", repl = "\n\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "سطر جديد", repl = "\n", isNewline = true, attachLeft = true, attachRight = true },
    { pat = "علامة استفهام", repl = "؟", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "فاصلة", repl = "،", isNewline = false, attachLeft = true, attachRight = false },
    { pat = "نقطة", repl = ".", isNewline = false, attachLeft = true, attachRight = false },
  }
  for _, rule in ipairs(rules) do
    local pat = rule.pat
    local repl = rule.repl
    local lowerOut = out:lower()
    local pos = 1
    while true do
      local s, e = lowerOut:find(pat, pos, true)
      if not s then break end
      local beforeOk = isBoundaryBefore(out, s)
      local afterOk = isBoundaryAfter(out, e)
      if beforeOk and afterOk then
        local rawLeft = out:sub(1, s - 1)
        local left = (rule.attachLeft ~= false) and rawLeft:gsub("[ \t]+$", "") or rawLeft
        local rawRight = out:sub(e + 1)
        local right = rawRight:gsub("^[ \t]+", "")
        local mid = repl
        if not rule.isNewline and not rule.attachRight and right ~= "" and right:sub(1, 1):match("[%s%p]") == nil then
          mid = repl .. " "
        end
        out = left .. mid .. right
        lowerOut = out:lower()
        pos = #left + #mid + 1
      else
        pos = e + 1
      end
    end
  end

  local hadEditCommand = false
  local editPatterns = {
    { pat = "clear all", mode = "clear_all" },
    { pat = "start over", mode = "clear_all" },
    { pat = "erase everything", mode = "clear_all" },
    { pat = "undo last line", mode = "line" },
    { pat = "scratch that", mode = "clause" },
    { pat = "cancel that", mode = "clause" },
    { pat = "delete last word", mode = "word" },
    { pat = "undo last word", mode = "word" },
    { pat = "remove last word", mode = "word" },
    -- Multilingual edit commands
    { pat = "पछिल्लो वाक्य हटाऊ", mode = "clause" },
    { pat = "अन्तिम शब्द हटाऊ", mode = "word" },
    { pat = "सबै मेटाऊ", mode = "clear_all" },
    { pat = "सबै हटाऊ", mode = "clear_all" },
    { pat = "पिछला शब्द हटाओ", mode = "word" },
    { pat = "सब कुछ मिटाओ", mode = "clear_all" },
    { pat = "सब साफ़ करो", mode = "clear_all" },
    { pat = "borrar todo", mode = "clear_all" },
    { pat = "borra eso", mode = "clause" },
    { pat = "apagar tudo", mode = "clear_all" },
    { pat = "desfazer isso", mode = "clause" },
    { pat = "hapus semua", mode = "clear_all" },
    { pat = "hapus itu", mode = "clause" },
    { pat = "hepsini temizle", mode = "clear_all" },
    { pat = "bunu sil", mode = "clause" },
    { pat = "очисти всё", mode = "clear_all" },
    { pat = "отмени это", mode = "clause" },
    { pat = "امسح الكل", mode = "clear_all" },
    { pat = "تراجع عن ذلك", mode = "clause" },
  }
  while true do
    local lowerOut = out:lower()
    local bestS, bestE, bestMode = nil, nil, nil
    for _, ep in ipairs(editPatterns) do
      local searchPos = 1
      while true do
        local s, e = lowerOut:find(ep.pat, searchPos, true)
        if not s then break end
        local beforeOk = isBoundaryBefore(out, s)
        local afterOk = isBoundaryAfter(out, e)
        if beforeOk and afterOk then
          if not bestS or s < bestS then
            bestS, bestE, bestMode = s, e, ep.mode
          end
          break
        end
        searchPos = e + 1
      end
    end
    if not bestS then
      break
    end
    hadEditCommand = true
    local leftRaw = out:sub(1, bestS - 1):gsub("[ \t]+$", "")
    local rightRaw = out:sub(bestE + 1):gsub("^[ \t]+", "")
    local leftKept = ""
    if bestMode == "clear_all" then
      leftKept = ""
    elseif bestMode == "line" then
      local prevNl = leftRaw:match("^.*()\n")
      if prevNl then
        leftKept = leftRaw:sub(1, prevNl - 1):gsub("[ \t]+$", "")
      else
        leftKept = ""
      end
    elseif bestMode == "clause" then
      local leftForClause = leftRaw:gsub("[ \t]*[%.!%?।،؟]+$", "")
      local lastBoundary = leftForClause:match("^.*()[%.!%?\n]")
      if lastBoundary then
        leftKept = leftForClause:sub(1, lastBoundary)
      else
        leftKept = ""
      end
    else
      leftKept = leftRaw:gsub("[,;:]*$", ""):gsub("[ \t]*%S+$", ""):gsub("[ \t]+$", "")
    end
    if leftKept == "" then
      out = rightRaw
    elseif rightRaw == "" then
      out = leftKept
    elseif rightRaw:sub(1, 1):match("[%s%.,!%?%;%:]") or leftKept:sub(-1):match("%s") then
      out = leftKept .. rightRaw
    else
      out = leftKept .. " " .. rightRaw
    end
  end

  out = trim(out)
  if hadEditCommand and out ~= "" then
    out = out:gsub("^%l", string.upper)
    out = out:gsub("([%.!%?][ \t]+)(%l)", function(sep, ch)
      return sep .. string.upper(ch)
    end)
  end
  return out
end

function getGlobalAIPersonaInstruction()
  local rule = trim(tostring((settings and settings.customAiPersona) or ""))
  if rule == "" then
    return ""
  end
  return "Follow this global user rule strictly: " .. rule .. "\n"
end

function getMultilingualPreserveInstruction(isTranslating)
  if isTranslating or not (settings and settings.multilingualPreserve) then
    return ""
  end
  return "Preserve any natural mixed-language or code-switched phrases cleanly without forcing them into a single language.\n"
end

function maskSensitiveText(text, tagSuffix)
  local out = tostring(text or "")
  if out == "" then
    return out, {}
  end
  local sfx = tostring(tagSuffix or "")
  local tokenMap = {}
  local counters = { email = 0, phone = 0, num = 0, otp = 0 }
  local function alloc(kind, original)
    counters[kind] = (counters[kind] or 0) + 1
    local tok = "QADMASK" .. sfx .. kind:upper() .. tostring(counters[kind]) .. "X"
    tokenMap[tok] = original
    return tok
  end
  out = out:gsub("[A-Za-z0-9_.+-]+@[A-Za-z0-9-]+%.[A-Za-z0-9-.]+", function(m)
    return alloc("email", m)
  end)
  out = out:gsub("%+[%d][%d%- %(%)]+%d", function(m)
    local digits = m:gsub("%D", "")
    if #digits >= 7 and #digits <= 16 then
      return alloc("phone", m)
    end
    return m
  end)
  out = out:gsub("(%f[%a][Oo][Tt][Pp]%f[%A][ :%-]*)(%d%d%d%d%d?%d?%d?%d?)", function(prefix, code)
    return prefix .. alloc("otp", code)
  end)
  out = out:gsub("(%f[%a][Cc][Oo][Dd][Ee]%f[%A][ :%-]*)(%d%d%d%d%d?%d?%d?%d?)", function(prefix, code)
    return prefix .. alloc("otp", code)
  end)
  out = out:gsub("(%f[%a][Pp][Ii][Nn]%f[%A][ :%-]*)(%d%d%d%d%d?%d?%d?%d?)", function(prefix, code)
    return prefix .. alloc("otp", code)
  end)
  out = out:gsub("%f[%d]%d[%d %-]+%d%f[%D]", function(m)
    local digits = m:gsub("%D", "")
    if #digits >= 10 and #digits <= 19 then
      return alloc("num", m)
    end
    return m
  end)
  return out, tokenMap
end

function unmaskSensitiveText(text, tokenMap)
  local out = tostring(text or "")
  if out == "" or type(tokenMap) ~= "table" then
    return out
  end
  local toks = {}
  for tok, _ in pairs(tokenMap) do
    table.insert(toks, tok)
  end
  table.sort(toks, function(a, b) return #a > #b end)
  for _, tok in ipairs(toks) do
    local orig = tokenMap[tok]
    local escaped = tok:gsub("(%W)", "%%%1")
    out = out:gsub(escaped, function() return orig end)
  end
  return out
end

function loadVoiceSnippets()
  local raw = prefs.getString("voice_snippets_json", (settings and settings.voiceSnippetsJson) or "")
  if raw == "" then
    return {}
  end
  local ok, decoded = pcall(cjson.decode, raw)
  if not ok or type(decoded) ~= "table" then
    return {}
  end
  local out = {}
  for k, v in pairs(decoded) do
    if type(k) == "string" and trim(k) ~= "" and type(v) == "string" and trim(v) ~= "" then
      out[trim(k)] = v
    elseif type(k) == "number" and type(v) == "table" and type(v.trigger) == "string" and trim(v.trigger) ~= "" and type(v.expansion) == "string" then
      out[trim(v.trigger)] = v.expansion
    end
  end
  return out
end

function saveVoiceSnippets(tbl)
  local clean = {}
  for k, v in pairs(tbl or {}) do
    local tk = trim(tostring(k or ""))
    local tv = tostring(v or "")
    if tk ~= "" and tv ~= "" then
      clean[tk] = tv
    end
  end
  local encoded = cjson.encode(clean)
  if encoded == "[]" then
    encoded = "{}"
  end
  settings.voiceSnippetsJson = encoded
  save("voice_snippets_json", encoded)
end

function applyVoiceSnippets(arg)
  if not arg or arg == "" then
    return arg
  end
  return replaceWholeTerms(arg, loadVoiceSnippets())
end

function loadDictationStats()
  local raw = prefs.getString("dictation_stats_json", (settings and settings.dictationStatsJson) or "")
  local todayStr = os.date("%Y-%m-%d")
  local base = {
    totalDictations = 0,
    totalWords = 0,
    totalCharacters = 0,
    aiEnhancements = 0,
    voiceDictations = 0,
    clipboardActions = 0,
    todayDate = todayStr,
    todayDictations = 0,
    todayWords = 0,
    styleCounts = {},
  }
  if raw == "" then
    return base
  end
  local ok, decoded = pcall(cjson.decode, raw)
  if not ok or type(decoded) ~= "table" then
    return base
  end
  base.totalDictations = math.max(0, tonumber(decoded.totalDictations) or 0)
  base.totalWords = math.max(0, tonumber(decoded.totalWords) or 0)
  base.totalCharacters = math.max(0, tonumber(decoded.totalCharacters) or 0)
  base.aiEnhancements = math.max(0, tonumber(decoded.aiEnhancements) or 0)
  base.voiceDictations = math.max(0, tonumber(decoded.voiceDictations) or 0)
  base.clipboardActions = math.max(0, tonumber(decoded.clipboardActions) or 0)
  if tostring(decoded.todayDate or "") == todayStr then
    base.todayDictations = math.max(0, tonumber(decoded.todayDictations) or 0)
    base.todayWords = math.max(0, tonumber(decoded.todayWords) or 0)
  end
  if type(decoded.styleCounts) == "table" then
    for k, v in pairs(decoded.styleCounts) do
      if type(k) == "string" and (tonumber(v) or 0) > 0 then
        base.styleCounts[k] = math.floor(tonumber(v))
      end
    end
  end
  return base
end

function saveDictationStats(st)
  local ok, encoded = pcall(cjson.encode, st)
  if ok and encoded then
    settings.dictationStatsJson = encoded
    save("dictation_stats_json", encoded)
  end
end

function recordDictationStats(finalText, usedAI, styleId, sourceType)
  local txt = trim(tostring(finalText or ""))
  if txt == "" then
    return
  end
  local st = loadDictationStats()
  local words, chars = countPreviewWordsAndChars(txt)
  st.todayDate = os.date("%Y-%m-%d")
  st.todayDictations = (st.todayDictations or 0) + 1
  st.todayWords = (st.todayWords or 0) + words
  st.totalDictations = (st.totalDictations or 0) + 1
  st.totalWords = (st.totalWords or 0) + words
  st.totalCharacters = (st.totalCharacters or 0) + chars
  if usedAI == true then
    st.aiEnhancements = (st.aiEnhancements or 0) + 1
  end
  if sourceType == "clipboard" then
    st.clipboardActions = (st.clipboardActions or 0) + 1
  else
    st.voiceDictations = (st.voiceDictations or 0) + 1
  end
  local sKey = normalizeTextStyle(styleId or "normal")
  st.styleCounts[sKey] = (tonumber(st.styleCounts[sKey]) or 0) + 1
  saveDictationStats(st)
end

function getEditTextSafe()
  local ok, ed = pcall(function()
    return service.getEditText()
  end)
  if ok then
    return ed
  end
  return nil
end

function isDeviceOffline()
  local okNet, offline = pcall(function()
    local connMgr = context.getSystemService(Context.CONNECTIVITY_SERVICE)
    if not connMgr then
      return false
    end
    local netInfo = connMgr.getActiveNetworkInfo()
    if netInfo == nil then
      return true
    end
    return netInfo.isConnected() == false
  end)
  return okNet and offline == true
end

function processTextWithAI(inputText, contextText, targetLang, opts)
  opts = opts or {}
  if not inputText or inputText == "" then
    service.speak(t("Error! No text to enhance."))
    return
  end
  local rawOriginal = opts.rawOriginal or inputText
  local processed = applySpokenCommands(inputText)
  if trim(processed) == "" then
    service.speak(t("Cancelled"))
    return
  end
  processed = processed:gsub("^%l", string.upper)
  processed = fixPunct(processed)
  processed = applyWordDictionary(processed)
  processed = applyVoiceSnippets(processed)

  local wordCount = 0
  for _ in processed:gmatch("%S+") do
    wordCount = wordCount + 1
  end

  local detectedPkg = (type(detectActivePackageName) == "function" and detectActivePackageName(opts.targetNode)) or ""
  local effectiveTranslate = (type(resolveEffectiveTranslateEnabled) == "function" and resolveEffectiveTranslateEnabled(detectedPkg, settings.translateText))
    or (settings.translateText == true)
  if opts.forceTranslate == true then
    effectiveTranslate = true
  elseif opts.forceTranslate == false then
    effectiveTranslate = false
  end
  local activeTargetLang = targetLang or (effectiveTranslate and settings.selectedTargetLanguage) or nil
  if effectiveTranslate and not targetLang and type(resolveEffectiveTargetLanguage) == "function" then
    activeTargetLang = resolveEffectiveTargetLanguage(detectedPkg, activeTargetLang)
  end
  local resolvedClearFirst = resolveClearBeforeInsert(opts.isTextBoxEnhance == true, opts.clearFirst)
  local activeStyleId = (opts.styleOverride and normalizeTextStyle(opts.styleOverride))
    or (type(resolveEffectiveTextStyle) == "function" and resolveEffectiveTextStyle(detectedPkg))
    or normalizeTextStyle(settings.selectedMode)
  local skipAIForShort = (activeStyleId == "normal" and not effectiveTranslate)
    and (wordCount == 1 or (settings.shortReplyVerbatim and wordCount <= 4 and not opts.isTextBoxEnhance and not opts.clipboardOnly))
  if skipAIForShort then
    local ed = opts.targetNode or getEditTextSafe()
    opts.usedAI = false
    finishAndDeliverText(ed, processed, rawOriginal, activeStyleId, false, resolvedClearFirst, opts, true)
    return
  end

if settings.useAIMode and isDeviceOffline() then
    if opts.isTextBoxEnhance or opts.clearFirst or opts.clipboardOnly then
      service.speak(t("Speech error: Network error"))
      return
    end
    local ed = opts.targetNode or getEditTextSafe()
    opts.usedAI = false
    finishAndDeliverText(ed, processed, rawOriginal, "normal", false, resolvedClearFirst, opts, true)
    return
  end

  if settings.useAIMode then
    acquireWakeLockSafe()
    local shouldForceEmojis = settings.addEmoji
    if shouldForceEmojis and (settings.smartEmojiGuard ~= false) and isEmojiSuppressedStyle(activeStyleId) then
      shouldForceEmojis = false
    end
    local ctxPrefix = (contextText and contextText ~= "") and ("The context of the text is: " .. contextText .. "\n") or ""
    local emojiRule = shouldForceEmojis and "Incorporate suitable emojis where they add value.\n" or "Preserve any existing emojis in the input if appropriate, but do not add new decorative emojis.\n"
    local styleInstruction = getTextStyleInstruction(activeStyleId)
    local depthInstruction = (type(getRewriteDepthInstruction) == "function" and getRewriteDepthInstruction(settings.rewriteDepth)) or ""
    local personaInstruction = getGlobalAIPersonaInstruction()
    local multilingualRule = getMultilingualPreserveInstruction(effectiveTranslate)
    local noMarkdownRule = "Use plain text ONLY. NEVER use Markdown formatting, asterisks (*), double asterisks (**), hashtags (#), bullet points, or backticks.\n"
    local textForAI = processed
    local maskMap = nil
    if settings.privacyShield then
      textForAI, maskMap = maskSensitiveText(processed)
    end
    local finalPrompt
    local isTranslated = false

    if effectiveTranslate and activeTargetLang then
      isTranslated = true
      finalPrompt = ctxPrefix
        .. personaInstruction
        .. "Your task is to translate and refine the following text with excellent grammar and punctuation. "
        .. emojiRule
        .. styleInstruction
        .. depthInstruction
        .. noMarkdownRule
        .. "Deliver the complete translation in " .. activeTargetLang .. ".\n"
        .. "properly maintain the dialect of the text in translation language, Output ONLY the final result—never include introductions, explanations, or phrases like 'Here is the refined text' or 'Here is the enhanced content'.\nNo disclaimers, refusals, or meta-commentary are permitted.\n\nText:\n"
        .. textForAI
    else
      finalPrompt = ctxPrefix
        .. personaInstruction
        .. multilingualRule
        .. "Your task is to polish and enhance the following text with excellent grammar and punctuation. Present the refined text in the same language as the input text. "
        .. emojiRule
        .. styleInstruction
        .. depthInstruction
        .. noMarkdownRule
        .. "Output ONLY the final result—never include introductions, explanations, or phrases like 'Here is the refined text' or 'Here is the enhanced content'.\nNo disclaimers, refusals, or meta-commentary are permitted.\n\nText:\n"
        .. textForAI
    end

    requestUnifiedAI(finalPrompt, function(replyText)
      local finalReply = replyText
      if maskMap then
        finalReply = unmaskSensitiveText(replyText, maskMap)
      end
      enhanceResult(finalReply, false, {
        rawText = rawOriginal,
        targetNode = opts.targetNode,
        clearFirst = resolvedClearFirst,
        styleId = activeStyleId,
        translated = isTranslated,
        usedAI = true,
        clipboardOnly = (opts.clipboardOnly == true),
        redictateFn = opts.redictateFn,
        onAfterPreviewInsert = opts.onAfterPreviewInsert,
        suppressPreview = opts.suppressPreview,
      })
    end, function(errCode, errReason)
      releaseWakeLockSafe()
      local detail = trim(tostring(errReason or ""))
      if not opts.isTextBoxEnhance and not opts.clearFirst and not opts.clipboardOnly then
        local ed = opts.targetNode or getEditTextSafe()
        opts.usedAI = false
        finishAndDeliverText(ed, processed, rawOriginal, "normal", false, resolvedClearFirst, opts, false)
        local fallbackMsg = t("AI unavailable, saved raw text")
        if detail ~= "" then
          service.speak(fallbackMsg .. " (" .. detail .. ")")
        else
          service.speak(fallbackMsg)
        end
      else
        if detail ~= "" then
          service.speak(t("Error! Please try again.") .. " (" .. detail .. ")")
        else
          service.speak(t("Error! Please try again."))
        end
      end
    end)
  else
    local ed = opts.targetNode or getEditTextSafe()
    opts.usedAI = false
    finishAndDeliverText(ed, processed, rawOriginal, "normal", false, resolvedClearFirst, opts, true)
  end
end

local function promptContextAndProcess(inputText, targetLang, opts)
  if settings.provideContextForAI and settings.useAIMode then
    contextInputDlg = dlgCreate(t("Enter Your Context"), {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "20dp",
      {
        EditText,
        id = "context_input",
        layout_width = "fill",
        layout_height = "120dp",
        hint = t("Enter Your Context for AI"),
        backgroundColor = "#FFFFFF",
        textColor = "#000000",
        padding = "10dp",
        textSize = 14,
        gravity = "top",
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "15dp",
        btn(t("Done"), "#4CAF50", function()
          vibrate()
          local ctxVal = trim(tostring(context_input.getText()))
          contextInputDlg.dismiss()
          processTextWithAI(inputText, ctxVal, targetLang, opts)
        end, 1),
        btn(t("Cancel"), "#F44336", function()
          vibrate()
          contextInputDlg.dismiss()
          processTextWithAI(inputText, "", targetLang, opts)
        end, 1),
      },
    })
  else
    processTextWithAI(inputText, "", targetLang, opts)
  end
end

handleCommand = promptContextAndProcess

local function getSpeechErrorMessage(errCode)
  local code = tonumber(errCode) or 0
  local map = {
    [1] = "Speech error: Network timeout",
    [2] = "Speech error: Network error",
    [3] = "Speech error: Audio recording error",
    [4] = "Speech error: Server error",
    [5] = "Speech error: Client error",
    [6] = "Speech error: Speech timeout",
    [7] = "Speech error: No speech detected",
    [8] = "Speech error: Recognizer busy",
    [9] = "Speech error: Microphone permission denied",
  }
  return t(map[code] or "Error! Please try again.")
end

speechLoopEpoch = 0

function runSpeechRecognition(langName, allowContinuous, onTextCallback)
  local currentEpoch = speechLoopEpoch
  local okAvail, isAvail = pcall(function()
    if SpeechRecognizer and SpeechRecognizer.isRecognitionAvailable then
      return SpeechRecognizer.isRecognitionAvailable(this)
    end
    return true
  end)
  if okAvail and isAvail == false then
    service.speak(t("Speech recognition is not available on this device"))
    return
  end
  if settings.vibrateOnStartEnd then
    vibrate(85)
  end
  if settings.playSound then
    pcall(function() service.playSoundTick() end)
  end
  acquireWakeLockSafe()
  local okSR, recognizer = pcall(function() return SpeechRecognizer.createSpeechRecognizer(this) end)
  if not okSR or not recognizer then
    releaseWakeLockSafe()
    service.speak(t("Speech recognition is not available on this device"))
    return
  end

  local listenerFinished = false
  local listener = luajava.createProxy("android.speech.RecognitionListener", {
    onResults = function(resultsBundle)
      if listenerFinished then return end
      listenerFinished = true
      local scheduleContinuousLang = nil
      local matches = resultsBundle and resultsBundle.getParcelableArrayList and resultsBundle.getParcelableArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
      local recognized = (matches and matches.size() > 0) and tostring(matches.get(0) or "") or ""
      if trim(recognized) ~= "" then
        local normalizedCmd = trim(recognized):lower():gsub("[%.!%?]+$", "")
        if allowContinuous and settings.useContinuousVoiceDictation and not onTextCallback and (normalizedCmd == "stop dictation" or normalizedCmd == "stop listening") then
          service.speak(t("Continuous dictation stopped"))
        elseif type(onTextCallback) == "function" then
          onTextCallback(recognized)
        else
          local detectedPkg = (type(detectActivePackageName) == "function" and detectActivePackageName(nil)) or ""
          local effectiveTranslate = (type(resolveEffectiveTranslateEnabled) == "function" and resolveEffectiveTranslateEnabled(detectedPkg, settings.translateText))
            or (settings.translateText == true)
          local tgtLang = nil
          if effectiveTranslate then
            if langName == settings.selectedLanguage then
              tgtLang = settings.selectedTargetLanguage
            elseif langName == settings.selectedTargetLanguage then
              tgtLang = settings.selectedLanguage
            end
          end
          local contLang = (allowContinuous and settings.useContinuousVoiceDictation and currentEpoch == speechLoopEpoch)
            and ((langName == settings.selectedTargetLanguage and settings.selectedTargetLanguage) or settings.selectedLanguage)
            or nil
          handleCommand(recognized, tgtLang, {
            isVoice = true,
            redictateFn = function()
              runSpeechRecognition(langName, allowContinuous)
            end,
            onAfterPreviewInsert = contLang and function()
              if currentEpoch == speechLoopEpoch and type(task) == "function" then
                task(250, function()
                  if currentEpoch == speechLoopEpoch then
                    runSpeechRecognition(contLang, true)
                  end
                end)
              end
            end or nil,
          })
          if contLang and not settings.showPreview then
            scheduleContinuousLang = contLang
          end
        end
      else
        service.speak(t("Speech error: No speech detected"))
      end
      if settings.playSound then
        pcall(function() service.playSoundTick() end)
      end
      pcall(function() recognizer.destroy() end)
      if settings.vibrateOnStartEnd then
        vibrate(87)
      end
      unregisterProximitySensor()
      releaseWakeLockSafe()
      if scheduleContinuousLang and currentEpoch == speechLoopEpoch then
        task(300, function()
          if currentEpoch == speechLoopEpoch then
            runSpeechRecognition(scheduleContinuousLang, true)
          end
        end)
      end
    end,
    onError = function(errCode)
      if listenerFinished then return end
      listenerFinished = true
      service.speak(getSpeechErrorMessage(errCode))
      pcall(function() recognizer.destroy() end)
      if settings.playSound then
        pcall(function() service.playSoundTick() end)
      end
      if settings.vibrateOnStartEnd then
        vibrate(87)
      end
      unregisterProximitySensor()
      releaseWakeLockSafe()
    end,
  })

  local okListen = pcall(function()
    local intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
    intent.putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
    intent.putExtra(RecognizerIntent.EXTRA_LANGUAGE, languageCodes[langName] or "en-US")
    intent.putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, this.getPackageName())
    local silenceMs = tonumber(settings.speechTimeoutMs) or 0
    if silenceMs > 0 then
      pcall(function()
        intent.putExtra("android.speech.extras.SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS", silenceMs)
        intent.putExtra("android.speech.extras.SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS", silenceMs)
      end)
    end
    recognizer.setRecognitionListener(listener)
    recognizer.startListening(intent)
  end)
  if not okListen then
    pcall(function() recognizer.destroy() end)
    releaseWakeLockSafe()
    service.speak(t("Could not start speech recognition"))
  end
end

function startChatVoiceInput(onTextCallback)
  runSpeechRecognition(settings.selectedLanguage, false, onTextCallback)
end

function startSpeechRecognition()
  runSpeechRecognition(settings.selectedLanguage, true)
end

function startTargetLanguageSpeechRecognition()
  runSpeechRecognition(settings.selectedTargetLanguage, true)
end

local function extractEditBoxText(node)
  if not node then
    return nil
  end
  local okText, rawTxt = pcall(function()
    if service.hasNodeInfoText and not service.hasNodeInfoText(node) then
      return nil
    end
    return node.text
  end)
  if okText and rawTxt ~= nil then
    local cleaned = trim(tostring(rawTxt))
    if cleaned ~= "" then
      return cleaned
    end
  end
  return nil
end

local function runEnhanceFromTextBox(isTargetMode, waitSpeechKey)
  task(5, function()
    local node = getEditTextSafe()
    if not node then
      service.speak(t("Text box is not available on the screen."))
      return
    end
    local boxText = extractEditBoxText(node)
    if boxText and boxText ~= "" then
      local targetLang = nil
      if settings.translateText then
        targetLang = isTargetMode and settings.selectedLanguage or settings.selectedTargetLanguage
      end
      service.speak(t(waitSpeechKey))
      handleCommand(boxText, targetLang, {
        targetNode = node,
        isTextBoxEnhance = true,
        rawOriginal = boxText,
        redictateFn = function()
          runSpeechRecognition(settings.selectedLanguage, true)
        end,
      })
    else
      service.speak(t("Error! No text to enhance."))
    end
  end)
end

function enhanceTextInSourceLanguage()
  runEnhanceFromTextBox(false, "Please wait... enhancing the text in source language")
end

function enhanceTextInTargetLanguage()
  runEnhanceFromTextBox(true, "Please wait... enhancing the text in target language")
end

function getClipboardTextSafe()
  local textVal = ""
  pcall(function()
    local cm = context and context.getSystemService and context.getSystemService(Context.CLIPBOARD_SERVICE)
    if cm and cm.hasPrimaryClip and cm.hasPrimaryClip() then
      local clip = cm.getPrimaryClip()
      if clip and clip.getItemCount and clip.getItemCount() > 0 then
        local item = clip.getItemAt(0)
        if item then
          local cs = nil
          if item.coerceToText and context then
            cs = item.coerceToText(context)
          elseif item.getText then
            cs = item.getText()
          end
          if cs ~= nil then
            textVal = tostring(cs)
          end
        end
      end
    elseif cm and cm.getText then
      local cs = cm.getText()
      if cs ~= nil then
        textVal = tostring(cs)
      end
    end
  end)
  if trim(textVal) == "" then
    pcall(function()
      if service and type(service.paste) == "function" then
        local p = service.paste()
        if type(p) == "string" then
          textVal = p
        end
      end
    end)
  end
  return tostring(textVal or "")
end

function enhanceOrTranslateClipboard(translateMode)
  if translateMode and not settings.useAIMode then
    service.speak(t("AI mode has been disabled"))
    return false
  end
  local clipTxt = trim(getClipboardTextSafe())
  if clipTxt == "" then
    service.speak(t("Clipboard is empty"))
    return false
  end
  local tgtLang = translateMode and (settings.selectedTargetLanguage or "English (United States)") or nil
  if translateMode then
    service.speak(t("Translating clipboard text..."))
  else
    service.speak(t("Enhancing clipboard text..."))
  end
  handleCommand(clipTxt, tgtLang, {
    clipboardOnly = true,
    forceTranslate = (translateMode == true),
    rawOriginal = clipTxt,
  })
  return true
end

function runSpokenAICommand(mockInstruction)
  if not settings.useAIMode then
    service.speak(t("AI mode has been disabled"))
    return false
  end
  if isDeviceOffline() then
    service.speak(t("Speech error: Network error"))
    return false
  end
  local targetNode = getEditTextSafe()
  local targetTxt = targetNode and extractEditBoxText(targetNode) or ""
  local clipMode = false
  if trim(targetTxt) == "" then
    targetTxt = trim(getClipboardTextSafe())
    clipMode = true
  end
  if trim(targetTxt) == "" then
    service.speak(t("Error! No text to enhance."))
    return false
  end
  local function executeInstruction(instruction)
    local cmdTxt = trim(tostring(instruction or ""))
    if cmdTxt == "" then
      service.speak(t("Error! No text to enhance."))
      return
    end
    local maskMap = nil
    local textForAI = targetTxt
    if settings.privacyShield then
      textForAI, maskMap = maskSensitiveText(targetTxt)
    end
    local detectedPkg = (type(detectActivePackageName) == "function" and detectActivePackageName(targetNode)) or ""
    local activeStyleId = (type(resolveEffectiveTextStyle) == "function" and resolveEffectiveTextStyle(detectedPkg)) or normalizeTextStyle(settings.selectedMode)
    local personaRule = getGlobalAIPersonaInstruction()
    local noMd = "Use plain text ONLY. NEVER use Markdown formatting, asterisks (*), double asterisks (**), hashtags (#), bullet points, or backticks.\n"
    local promptText = personaRule
      .. "Follow the user's spoken editing instruction accurately and transform the target text.\n"
      .. noMd
      .. "Output ONLY the final transformed text without introductions or commentary.\n\n"
      .. "Instruction: " .. cmdTxt .. "\n\nTarget Text:\n" .. textForAI
    service.speak(t("Applying your AI instruction..."))
    requestUnifiedAI(promptText, function(replyText)
      local finalReply = maskMap and unmaskSensitiveText(replyText, maskMap) or replyText
      enhanceResult(finalReply, false, {
        rawText = targetTxt,
        targetNode = (not clipMode) and targetNode or nil,
        clearFirst = true,
        styleId = activeStyleId,
        translated = false,
        usedAI = true,
        clipboardOnly = clipMode,
      })
    end, function(_, errReason)
      local detail = trim(tostring(errReason or ""))
      service.speak(t("Error! Please try again.") .. (detail ~= "" and (" (" .. detail .. ")") or ""))
    end)
  end
  if type(mockInstruction) == "string" and trim(mockInstruction) ~= "" then
    executeInstruction(mockInstruction)
    return true
  end
  service.speak(t("Speak your AI instruction now..."))
  runSpeechRecognition(settings.selectedLanguage, false, executeInstruction)
  return true
end

function proofreadTextBox()
  local targetNode = getEditTextSafe()
  local txt = targetNode and extractEditBoxText(targetNode) or ""
  local clipMode = false
  if trim(txt) == "" then
    txt = trim(getClipboardTextSafe())
    clipMode = true
  end
  if trim(txt) == "" then
    service.speak(t("Error! No text to enhance."))
    return false
  end
  toggleConfiguredTTSSpeak(txt)
  showTranscriptionPreviewDialog(txt, (not clipMode) and targetNode or nil, true, {
    rawText = txt,
    usedAI = false,
    clipboardOnly = clipMode,
  })
  return true
end

function runContextualSmartReply(mockReplyIdea)
  if not settings.useAIMode then
    service.speak(t("AI mode has been disabled"))
    return false
  end
  if isDeviceOffline() then
    service.speak(t("Speech error: Network error"))
    return false
  end
  local clipCtx = trim(getClipboardTextSafe())
  if clipCtx == "" then
    service.speak(t("Copy a message to clipboard first to draft a reply"))
    return false
  end
  local targetNode = getEditTextSafe()
  local clipOnly = (targetNode == nil)
  local function generateReply(ideaText)
    local rawIdea = trim(tostring(ideaText or ""))
    if rawIdea == "" then
      service.speak(t("Error! No text to enhance."))
      return
    end
    local combinedMap = {}
    local safeCtx, safeIdea = clipCtx, rawIdea
    if settings.privacyShield then
      local cMap, iMap
      safeCtx, cMap = maskSensitiveText(clipCtx, "A")
      safeIdea, iMap = maskSensitiveText(rawIdea, "B")
      for k, v in pairs(cMap) do combinedMap[k] = v end
      for k, v in pairs(iMap) do combinedMap[k] = v end
    end
    local detectedPkg = (type(detectActivePackageName) == "function" and detectActivePackageName(targetNode)) or ""
    local activeStyleId = (type(resolveEffectiveTextStyle) == "function" and resolveEffectiveTextStyle(detectedPkg)) or normalizeTextStyle(settings.selectedMode)
    local effectiveTranslate = (type(resolveEffectiveTranslateEnabled) == "function" and resolveEffectiveTranslateEnabled(detectedPkg, settings.translateText)) or (settings.translateText == true)
    local tgtLang = (effectiveTranslate and ((type(resolveEffectiveTargetLanguage) == "function" and resolveEffectiveTargetLanguage(detectedPkg, settings.selectedTargetLanguage)) or settings.selectedTargetLanguage)) or nil
    local styleInstr = getTextStyleInstruction(activeStyleId)
    local personaRule = getGlobalAIPersonaInstruction()
    local multiRule = getMultilingualPreserveInstruction(effectiveTranslate)
    local noMd = "Use plain text ONLY. NEVER use Markdown formatting, asterisks (*), double asterisks (**), hashtags (#), bullet points, or backticks.\n"
    local langInstr = (effectiveTranslate and tgtLang) and ("Write the complete reply in " .. tgtLang .. ".\n") or "Write the reply in the natural language matching the user's idea or incoming message.\n"
    local promptText = personaRule
      .. "You are drafting a ready-to-send reply to an incoming message based on the user's brief spoken note.\n"
      .. styleInstr
      .. multiRule
      .. langInstr
      .. noMd
      .. "Output ONLY the final reply text without commentary or greetings unless natural.\n\n"
      .. "Incoming Message:\n" .. safeCtx .. "\n\nUser Reply Note:\n" .. safeIdea
    service.speak(t("Drafting smart reply..."))
    requestUnifiedAI(promptText, function(replyText)
      local finalReply = settings.privacyShield and unmaskSensitiveText(replyText, combinedMap) or replyText
      enhanceResult(finalReply, false, {
        rawText = rawIdea,
        targetNode = targetNode,
        clearFirst = resolveClearBeforeInsert(false, nil),
        styleId = activeStyleId,
        translated = (effectiveTranslate == true),
        usedAI = true,
        clipboardOnly = clipOnly,
      })
    end, function(_, errReason)
      local detail = trim(tostring(errReason or ""))
      service.speak(t("Error! Please try again.") .. (detail ~= "" and (" (" .. detail .. ")") or ""))
    end)
  end
  if type(mockReplyIdea) == "string" and trim(mockReplyIdea) ~= "" then
    generateReply(mockReplyIdea)
    return true
  end
  service.speak(t("Speak your reply idea now..."))
  runSpeechRecognition(settings.selectedLanguage, false, generateReply)
  return true
end

function loadRecent()
  recentLanguages = {}
  local raw = prefs.getString("recent_languages", "")
  if raw ~= "" then
    for lang in raw:gmatch("[^,]+") do
      table.insert(recentLanguages, lang)
    end
  end
end

local function saveRecentLanguages()
  save("recent_languages", table.concat(recentLanguages, ","))
end

function addRecent(arg)
  for idx, lang in ipairs(recentLanguages) do
    if lang == arg then
      table.remove(recentLanguages, idx)
      break
    end
  end
  table.insert(recentLanguages, 1, arg)
  if #recentLanguages > maxRecentLanguages then
    table.remove(recentLanguages)
  end
  saveRecentLanguages()
end

local function loadWordDictionary()
  wordDict = {}
  ensureDirExists(dataDir)
  local f = io.open(dataDir .. "word_dictionary.txt", "r")
  if f then
    for line in f:lines() do
      local src, repl = line:match("(.+)|(.+)")
      if src and repl then
        wordDict[src] = repl
      end
    end
    f:close()
  end
end

local function saveWordDictionary()
  ensureDirExists(dataDir)
  local f = io.open(dataDir .. "word_dictionary.txt", "w")
  if f then
    for src, repl in pairs(wordDict) do
      f:write(src .. "|" .. repl .. "\n")
    end
    f:close()
  end
end

function showCustomAPIDialog()
  customApiDlg = dlgCreate(t("Custom API Configuration"), {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "18dp",
      {
        TextView,
        text = t("Primary Custom API"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 14,
        padding = "6dp",
      },
      {
        TextView,
        text = t("Base URL"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        EditText,
        id = "custom_base_url_input",
        layout_width = "fill",
        layout_height = "wrap_content",
        hint = "https://api.openai.com/v1",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "12dp",
        textSize = 14,
        singleLine = true,
        text = settings.customBaseUrl,
      },
      {
        TextView,
        text = t("Key"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        EditText,
        id = "custom_api_key_input",
        layout_width = "fill",
        layout_height = "wrap_content",
        hint = t("Paste your API key here"),
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "12dp",
        textSize = 14,
        singleLine = true,
        text = settings.customApiKey,
      },
      {
        TextView,
        text = t("Model"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        EditText,
        id = "custom_model_input",
        layout_width = "fill",
        layout_height = "wrap_content",
        hint = "gpt-4o-mini",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "12dp",
        textSize = 14,
        singleLine = true,
        text = settings.customModel,
      },
      {
        TextView,
        text = t("Fallback Custom API (Optional)"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#FBBF24",
        textSize = 14,
        padding = "10dp",
      },
      {
        TextView,
        text = t("Fallback Base URL"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        EditText,
        id = "custom_fallback_base_url_input",
        layout_width = "fill",
        layout_height = "wrap_content",
        hint = "https://generativelanguage.googleapis.com/v1beta",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "12dp",
        textSize = 14,
        singleLine = true,
        text = settings.customFallbackBaseUrl or "",
      },
      {
        TextView,
        text = t("Fallback Key"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        EditText,
        id = "custom_fallback_api_key_input",
        layout_width = "fill",
        layout_height = "wrap_content",
        hint = t("Paste your fallback API key here"),
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "12dp",
        textSize = 14,
        singleLine = true,
        text = settings.customFallbackApiKey or "",
      },
      {
        TextView,
        text = t("Fallback Model"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        EditText,
        id = "custom_fallback_model_input",
        layout_width = "fill",
        layout_height = "wrap_content",
        hint = "gemini-2.5-flash",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "12dp",
        textSize = 14,
        singleLine = true,
        text = settings.customFallbackModel or "gpt-4o-mini",
      },
      {
        Switch,
        id = "custom_fallback_default_switch",
        text = t("Fallback to Quick Dictate Pro if Custom API fails"),
        layout_width = "fill",
        layout_height = "wrap_content",
        checked = (settings.fallbackToDefaultAI ~= false),
        textColor = "#FFFFFF",
        backgroundColor = "#1E293B",
        textSize = 13,
        padding = "12dp",
      },
      btn(t("Test Fallback API"), "#0369A1", function()
        vibrate()
        local fu = trim(tostring(custom_fallback_base_url_input.getText()))
        local fk = trim(tostring(custom_fallback_api_key_input.getText()))
        local fm = trim(tostring(custom_fallback_model_input.getText()))
        if fu == "" then
          service.speak(t("Please enter Fallback Base URL first"))
          return
        end
        service.speak(t("Testing API key..."))
        testCustomAPI(fu, fk, fm)
      end),
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "16dp",
        btn(t("Test"), "#0284C7", function()
          vibrate()
          local u = trim(tostring(custom_base_url_input.getText()))
          local k = trim(tostring(custom_api_key_input.getText()))
          local m = trim(tostring(custom_model_input.getText()))
          if u == "" then
            service.speak(t("Please enter Base URL first"))
            return
          end
          service.speak(t("Testing API key..."))
          testCustomAPI(u, k, m)
        end, 1),
        btn(t("Cancel"), "#475569", function()
          vibrate()
          customApiDlg.dismiss()
        end, 1),
        btn(t("OK"), "#16A34A", function()
          vibrate()
          local u = trim(tostring(custom_base_url_input.getText()))
          if u ~= "" and not u:find("^https?://") then u = "https://" .. u end
          local k = trim(tostring(custom_api_key_input.getText()))
          local m = trim(tostring(custom_model_input.getText()))
          local fu = trim(tostring(custom_fallback_base_url_input.getText()))
          if fu ~= "" and not fu:find("^https?://") then fu = "https://" .. fu end
          local fk = trim(tostring(custom_fallback_api_key_input.getText()))
          local fm = trim(tostring(custom_fallback_model_input.getText()))
          local fbDefault = custom_fallback_default_switch and custom_fallback_default_switch.isChecked() or false
          if u == "" and fu == "" and not fbDefault then
            service.speak(t("Please enter Base URL first"))
            return
          end
          if m == "" then m = "gpt-4o-mini" end
          if fm == "" then fm = "gpt-4o-mini" end
          settings.customBaseUrl = u
          settings.customApiKey = k
          settings.customModel = m
          settings.customFallbackBaseUrl = fu
          settings.customFallbackApiKey = fk
          settings.customFallbackModel = fm
          settings.fallbackToDefaultAI = fbDefault
          save("custom_base_url", u)
          save("custom_api_key", k)
          save("custom_model", m)
          save("custom_fallback_base_url", fu)
          save("custom_fallback_api_key", fk)
          save("custom_fallback_model", fm)
          save("fallback_to_default_ai", fbDefault)
          service.speak(t("Custom API key saved successfully"))
          customApiDlg.dismiss()
        end, 1),
      },
    },
  })
end

function testCustomAPI(baseUrl, apiKey, modelName)
  dispatchSingleCustomEndpoint(baseUrl, apiKey, modelName, "Reply with OK only.", function(reply)
    service.speak(t("API key is working correctly") .. ": " .. reply:sub(1, 60))
  end, function(code, errMsg)
    local detail = trim(tostring(errMsg or ""))
    if detail ~= "" then
      service.speak(t("Invalid API key or connection error") .. " (" .. detail .. ")")
    else
      service.speak(t("Invalid API key or connection error") .. " (" .. tostring(code) .. ")")
    end
  end)
end

local ACTION_MENU_DEFAULTS = {
  { id = "dictate_src", labelKey = "Start Voice Dictation With Source Language", defaultLabel = "Start Voice Dictation With Source Language", color = "#4CAF50" },
  { id = "dictate_tgt", labelKey = "Start Voice Dictation With Target Language", defaultLabel = "Start Voice Dictation With Target Language", color = "#FF5722" },
  { id = "enhance_src", labelKey = "Enhance Text from text box in source language", defaultLabel = "Enhance Text from text box in source language", color = "#2196F3" },
  { id = "enhance_tgt", labelKey = "Enhance Text from text box in target language", defaultLabel = "Enhance Text from text box in target language", color = "#673AB7" },
  { id = "spoken_ai_command", labelKey = "Spoken AI Instruction", defaultLabel = "Spoken AI Instruction", color = "#7C3AED" },
  { id = "proofread_box", labelKey = "Proofread Text Box", defaultLabel = "Proofread Text Box", color = "#0D9488" },
  { id = "smart_reply", labelKey = "Contextual Smart Reply", defaultLabel = "Contextual Smart Reply", color = "#2563EB" },
  { id = "clipboard_enhance", labelKey = "Enhance Clipboard Text", defaultLabel = "Enhance Clipboard Text", color = "#0EA5E9" },
  { id = "clipboard_translate", labelKey = "Translate Clipboard Text", defaultLabel = "Translate Clipboard Text", color = "#6366F1" },
  { id = "swap_langs", labelKey = "Swap Source & Target Languages", defaultLabel = "Swap Source & Target Languages", color = "#0284C7" },
  { id = "quick_preset", labelKey = "Switch Quick Preset", defaultLabel = "Switch Quick Preset", color = "#7C3AED" },
  { id = "text_style", labelKey = "Change Text Style", defaultLabel = "Change Text Style", color = "#0D9488" },
  { id = "app_rules", labelKey = "App Auto Style Rules", defaultLabel = "App Auto Style Rules", color = "#0F766E" },
  { id = "presets", labelKey = "Quick Presets", defaultLabel = "Quick Presets", color = "#6D28D9" },
  { id = "history", labelKey = "Dictation History & Undo", defaultLabel = "Dictation History & Undo", color = "#B45309" },
  { id = "undo_last", labelKey = "Undo Last Dictation", defaultLabel = "Undo Last Dictation", color = "#DC2626" },
  { id = "check_updates", labelKey = "Check for Updates & What's New", defaultLabel = "Check for Updates & What's New", color = "#0369A1" },
  { id = "help_guide", labelKey = "Help & Guide", defaultLabel = "Help & Guide", color = "#0284C7" },
  { id = "settings", labelKey = "Settings", defaultLabel = "Settings", color = "#FF9800" },
  { id = "chat_ai", labelKey = "Chat with AI", defaultLabel = "Chat with AI", color = "#9C27B0" },
}

local function findActionMenuDef(id)
  for _, def in ipairs(ACTION_MENU_DEFAULTS) do
    if def.id == id then
      return def
    end
  end
  return nil
end

local function cloneDefaultActionMenuConfig()
  local list = {}
  for _, def in ipairs(ACTION_MENU_DEFAULTS) do
    table.insert(list, {
      id = def.id,
      enabled = true,
      customLabel = "",
    })
  end
  return list
end

function getActionMenuConfig()
  local raw = prefs.getString("custom_action_menu_json", "")
  if raw == "" and settings and settings.customActionMenuJson and settings.customActionMenuJson ~= "" then
    raw = settings.customActionMenuJson
  end
  if not raw or raw == "" then
    return cloneDefaultActionMenuConfig()
  end
  local ok, decoded = pcall(cjson.decode, raw)
  if not ok or type(decoded) ~= "table" then
    return cloneDefaultActionMenuConfig()
  end
  local result = {}
  local seen = {}
  for _, entry in ipairs(decoded) do
    if type(entry) == "table" and type(entry.id) == "string" and findActionMenuDef(entry.id) and not seen[entry.id] then
      seen[entry.id] = true
      table.insert(result, {
        id = entry.id,
        enabled = (entry.enabled ~= false),
        customLabel = (type(entry.customLabel) == "string" and entry.customLabel) or "",
      })
    end
  end
  for _, def in ipairs(ACTION_MENU_DEFAULTS) do
    if not seen[def.id] then
      table.insert(result, {
        id = def.id,
        enabled = true,
        customLabel = "",
      })
    end
  end
  return result
end

function saveActionMenuConfig(list)
  local ok, encoded = pcall(cjson.encode, list)
  if ok and encoded then
    settings.customActionMenuJson = encoded
    save("custom_action_menu_json", encoded)
  end
end

local function getActionMenuItemDisplayLabel(entry)
  if entry.customLabel and entry.customLabel ~= "" then
    return entry.customLabel
  end
  local def = findActionMenuDef(entry.id)
  if not def then
    return tostring(entry.id)
  end
  local translated = t(def.labelKey)
  if translated and translated ~= "" then
    return translated
  end
  return def.defaultLabel
end

function undoLastDictation()
  local rawTxt = trim(tostring((lastDictationUndoState and lastDictationUndoState.rawText) or ""))
  local outTxt = tostring((lastDictationUndoState and lastDictationUndoState.outputText) or "")
  if rawTxt == "" and type(loadDictationHistory) == "function" then
    local hist = loadDictationHistory()
    if hist and hist[1] and trim(hist[1].rawText or "") ~= "" then
      rawTxt = tostring(hist[1].rawText)
      outTxt = tostring(hist[1].outputText or "")
    end
  end
  if rawTxt == "" then
    service.speak(t("No recent dictation to undo"))
    return false
  end
  local ed = getEditTextSafe()
  if ed then
    local boxTxt = extractEditBoxText(ed) or ""
    if outTxt ~= "" and boxTxt == trim(outTxt) then
      local okRep = pcall(function()
        service.clear(ed)
        service.insert(ed, rawTxt)
      end)
      if okRep then
        service.speak(t("Raw text inserted"))
        return true
      end
    elseif outTxt ~= "" then
      local cleanOut = trim(outTxt)
      if #boxTxt >= #cleanOut and boxTxt:sub(-#cleanOut) == cleanOut then
        local prefix = boxTxt:sub(1, #boxTxt - #cleanOut)
        local okRep = pcall(function()
          service.clear(ed)
          service.insert(ed, prefix .. rawTxt)
        end)
        if okRep then
          service.speak(t("Raw text inserted"))
          return true
        end
      end
    end
  end
  pcall(function() service.copy(rawTxt) end)
  service.speak(t("Raw text copied to clipboard"))
  return false
end

function swapSourceTargetLanguages()
  local tmpSrc = settings.selectedLanguage
  settings.selectedLanguage = settings.selectedTargetLanguage
  settings.selectedTargetLanguage = tmpSrc
  save("selected_language", settings.selectedLanguage)
  save("selected_target_language", settings.selectedTargetLanguage)
  updateTTS()
  service.speak(string.format(t("Languages have been swapped. The language for dictation is now %s and the language for translation is %s"), settings.selectedLanguage, settings.selectedTargetLanguage))
end

local function runActionMenuItem(id)
  if id == "dictate_src" then
    startSpeechRecognition()
  elseif id == "dictate_tgt" then
    startTargetLanguageSpeechRecognition()
  elseif id == "enhance_src" then
    enhanceTextInSourceLanguage()
  elseif id == "enhance_tgt" then
    enhanceTextInTargetLanguage()
  elseif id == "spoken_ai_command" then
    runSpokenAICommand()
  elseif id == "proofread_box" then
    proofreadTextBox()
  elseif id == "smart_reply" then
    runContextualSmartReply()
  elseif id == "clipboard_enhance" then
    enhanceOrTranslateClipboard(false)
  elseif id == "clipboard_translate" then
    enhanceOrTranslateClipboard(true)
  elseif id == "swap_langs" then
    swapSourceTargetLanguages()
  elseif id == "quick_preset" then
    if type(showQuickPresetSwitcherDialog) == "function" then
      showQuickPresetSwitcherDialog()
    else
      showPresetsDialog()
    end
  elseif id == "text_style" then
    showTextStyleDialog()
  elseif id == "app_rules" then
    showAppStyleRulesDialog()
  elseif id == "presets" then
    showPresetsDialog()
  elseif id == "history" then
    showHistoryDialog()
  elseif id == "undo_last" then
    undoLastDictation()
  elseif id == "check_updates" then
    showUpdateAndWhatsNewDialog()
  elseif id == "help_guide" then
    if type(showHelpCenterDialog) == "function" then
      showHelpCenterDialog()
    end
  elseif id == "settings" then
    if settings.playSettingsSound then
      PlaySound("S M.mp3")
    end
    showSettings()
  elseif id == "chat_ai" then
    safeChatDialog()
  end
end

function showOptionsDialog()
  vibrate(70)
  local config = getActionMenuConfig()
  local activePkg = (type(detectActivePackageName) == "function" and detectActivePackageName(nil)) or ""
  local activeStyle = (type(resolveEffectiveTextStyle) == "function" and resolveEffectiveTextStyle(activePkg)) or settings.selectedMode
  local activeStyleLbl = (type(getTextStyleDisplayLabel) == "function" and getTextStyleDisplayLabel(activeStyle)) or tostring(activeStyle)
  local statusBanner = tostring(settings.selectedLanguage or "")
  if settings.translateText then
    statusBanner = statusBanner .. " -> " .. tostring(settings.selectedTargetLanguage or "")
  end
  statusBanner = statusBanner .. " | " .. activeStyleLbl .. " | AI: " .. ((settings.useAIMode and t("Yes")) or t("No"))

  local menuContainer = {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "10dp",
    {
      TextView,
      id = "action_menu_status_text",
      text = statusBanner,
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#38BDF8",
      backgroundColor = "#1E293B",
      padding = "10dp",
      textSize = 13,
      focusable = true,
    },
  }
  local shownCount = 0
  for _, entry in ipairs(config) do
    if entry.enabled then
      local def = findActionMenuDef(entry.id)
      local itemId = entry.id
      local bgColor = (def and def.color) or "#334155"
      shownCount = shownCount + 1
      table.insert(menuContainer, {
        Button,
        text = getActionMenuItemDisplayLabel(entry),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = bgColor,
        textColor = "#FFFFFF",
        padding = "10dp",
        allCaps = false,
        onClick = function()
          vibrate()
          actionPickerDlg.dismiss()
          runActionMenuItem(itemId)
        end,
      })
    end
  end
  if shownCount == 0 then
    table.insert(menuContainer, {
      Button,
      text = t("Settings"),
      layout_width = "fill",
      layout_height = "wrap_content",
      backgroundColor = "#FF9800",
      textColor = "#FFFFFF",
      padding = "10dp",
      allCaps = false,
      onClick = function()
        vibrate()
        actionPickerDlg.dismiss()
        showSettings()
      end,
    })
  end
  table.insert(menuContainer, {
    Button,
    text = t("Close"),
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#F44336",
    textColor = "#FFFFFF",
    padding = "10dp",
    allCaps = false,
    onClick = function()
      vibrate()
      actionPickerDlg.dismiss()
    end,
  })
  local scrollWrap = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    menuContainer,
  }
  actionPickerDlg = LuaDialog(this)
  actionPickerDlg.setView(loadlayout(scrollWrap))
  actionPickerDlg.setTitle(t("Actions Menu:"))
  actionPickerDlg.show()
end

function showCustomizeActionMenuDialog()
  if actionMenuDlg then
    pcall(function() actionMenuDlg.dismiss() end)
    actionMenuDlg = nil
  end
  local config = getActionMenuConfig()
  local container = {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "14dp",
    {
      TextView,
      text = t("Enable, disable, reorder, or rename Actions Menu items."),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#CBD5E1",
      textSize = 13,
      padding = "8dp",
    },
  }

  local function countEnabled(list)
    local c = 0
    for _, it in ipairs(list) do
      if it.enabled then c = c + 1 end
    end
    return c
  end

  local switchBindings = {}
  for idx, entry in ipairs(config) do
    local swId = "action_menu_sw_" .. idx
    local itemIndex = idx
    local label = getActionMenuItemDisplayLabel(entry)
    table.insert(switchBindings, { id = swId, index = itemIndex, label = label })
    table.insert(container, {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      backgroundColor = "#1E293B",
      padding = "8dp",
      {
        Switch,
        id = swId,
        text = itemIndex .. ". " .. label,
        layout_width = "fill",
        layout_height = "wrap_content",
        checked = entry.enabled,
        textColor = "#FFFFFF",
        textSize = 13,
        padding = "8dp",
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        {
          Button,
          text = t("Up"),
          layout_width = "0dp",
          layout_height = "wrap_content",
          layout_weight = 1,
          backgroundColor = (itemIndex > 1) and "#0284C7" or "#334155",
          textColor = "#FFFFFF",
          padding = "8dp",
          allCaps = false,
          onClick = function()
            vibrate()
            if itemIndex <= 1 then
              speakAndVibrate(t("Already at top"))
              return
            end
            local tmp = config[itemIndex - 1]
            config[itemIndex - 1] = config[itemIndex]
            config[itemIndex] = tmp
            saveActionMenuConfig(config)
            speakAndVibrate(t("Moved up"))
            showCustomizeActionMenuDialog()
          end,
        },
        {
          Button,
          text = t("Down"),
          layout_width = "0dp",
          layout_height = "wrap_content",
          layout_weight = 1,
          backgroundColor = (itemIndex < #config) and "#0284C7" or "#334155",
          textColor = "#FFFFFF",
          padding = "8dp",
          allCaps = false,
          onClick = function()
            vibrate()
            if itemIndex >= #config then
              speakAndVibrate(t("Already at bottom"))
              return
            end
            local tmp = config[itemIndex + 1]
            config[itemIndex + 1] = config[itemIndex]
            config[itemIndex] = tmp
            saveActionMenuConfig(config)
            speakAndVibrate(t("Moved down"))
            showCustomizeActionMenuDialog()
          end,
        },
        {
          Button,
          text = t("Rename"),
          layout_width = "0dp",
          layout_height = "wrap_content",
          layout_weight = 1,
          backgroundColor = "#7C3AED",
          textColor = "#FFFFFF",
          padding = "8dp",
          allCaps = false,
          onClick = function()
            vibrate()
            local renameDlg = LuaDialog(this)
            local dlgLayout = {
              LinearLayout,
              orientation = LinearLayout.VERTICAL,
              layout_width = "fill",
              layout_height = "wrap_content",
              backgroundColor = "#0F172A",
              padding = "14dp",
              {
                EditText,
                id = "action_menu_rename_input",
                text = getActionMenuItemDisplayLabel(config[itemIndex]),
                hint = t("Leave blank for default label"),
                layout_width = "fill",
                layout_height = "wrap_content",
                backgroundColor = "#1E293B",
                textColor = "#FFFFFF",
                hintTextColor = "#94A3B8",
                padding = "10dp",
              },
            }
            renameDlg.setTitle(t("Rename Action Item"))
            renameDlg.setView(loadlayout(dlgLayout))
            renameDlg.setButton(t("OK"), function()
              vibrate()
              local txt = trim(tostring(action_menu_rename_input.getText()))
              config[itemIndex].customLabel = txt
              saveActionMenuConfig(config)
              speakAndVibrate(t("Action label updated"))
              showCustomizeActionMenuDialog()
            end)
            renameDlg.setButton2(t("Cancel"), function()
              vibrate()
            end)
            renameDlg.show()
          end,
        },
      },
    })
  end

  table.insert(container, btn(t("Preview Actions Menu"), "#0284C7", function()
    vibrate()
    showOptionsDialog()
  end))
  table.insert(container, btn(t("Reset Default"), "#D97706", function()
    vibrate()
    saveActionMenuConfig(cloneDefaultActionMenuConfig())
    speakAndVibrate(t("Action menu reset to default"))
    showCustomizeActionMenuDialog()
  end))
  table.insert(container, btn(t("Back"), "#475569", function()
    vibrate()
    if actionMenuDlg then
      pcall(function() actionMenuDlg.dismiss() end)
      actionMenuDlg = nil
    end
  end))

  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    container,
  }
  actionMenuDlg = dlgCreate(t("Customize Action Menu"), layout)

  for _, binding in ipairs(switchBindings) do
    local sw = _G[binding.id]
    local idxRef = binding.index
    local lblRef = binding.label
    if sw then
      sw.setOnCheckedChangeListener({
        onCheckedChanged = function(btnView, isChecked)
          if not isChecked and countEnabled(config) <= 1 then
            btnView.setChecked(true)
            speakAndVibrate(t("At least one action must stay enabled"))
            return
          end
          vibrate()
          config[idxRef].enabled = isChecked
          saveActionMenuConfig(config)
          speakAndVibrate(lblRef .. " " .. (isChecked and t("enabled") or t("disabled")))
        end,
      })
    end
  end
end

function PlaySound(arg)
  pcall(function()
    local soundPath = pluginDir .. "S_S/" .. arg
    local f = io.open(soundPath, "r")
    if f then
      f:close()
      local mp = MediaPlayer()
      mp.setDataSource(soundPath)
      mp.prepare()
      mp.start()
      mp.setOnCompletionListener({
        onCompletion = function(player)
          pcall(function() player.release() end)
        end,
      })
      if mp.setOnErrorListener then
        mp.setOnErrorListener({
          onError = function(player)
            pcall(function() player.release() end)
            return true
          end,
        })
      end
    end
  end)
end

function bindSettingSwitch(sw, propName, prefKey, onKey, offKey, onChange)
  if not sw then return end
  sw.setOnCheckedChangeListener({
    onCheckedChanged = function(_, isChecked)
      vibrate()
      settings[propName] = isChecked
      save(prefKey, isChecked)
      if onChange then
        onChange(isChecked)
      end
      speakAndVibrate(isChecked and t(onKey) or t(offKey))
    end,
  })
end

function makeSwitchItem(idName, labelKey, checkedVal, enabledVal)
  local lbl = t(labelKey)
  local item = {
    Switch,
    id = idName,
    text = lbl,
    contentDescription = lbl,
    layout_width = "fill",
    layout_height = "wrap_content",
    checked = checkedVal,
    textColor = "#FFFFFF",
    backgroundColor = "#1E293B",
    textSize = 13,
    padding = "12dp",
  }
  if enabledVal ~= nil then
    item.enabled = enabledVal
  end
  return item
end

function showInsertIntoFieldDialog()
  if insertModeDlg then
    pcall(function() insertModeDlg.dismiss() end)
    insertModeDlg = nil
  end
  local function refreshInsertRadios()
    pcall(function()
      if rb_voice_clear then rb_voice_clear.setChecked(settings.voiceInsertMode == "clear_and_insert") end
      if rb_voice_append then rb_voice_append.setChecked(settings.voiceInsertMode ~= "clear_and_insert") end
      if rb_enhance_clear then rb_enhance_clear.setChecked(settings.enhanceInsertMode ~= "insert_without_clearing") end
      if rb_enhance_append then rb_enhance_append.setChecked(settings.enhanceInsertMode == "insert_without_clearing") end
    end)
  end

  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      {
        TextView,
        text = t("Clear and insert, or insert without clearing for Voice Typing and Text Enhancement separately or both."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#CBD5E1",
        textSize = 13,
        padding = "8dp",
      },
      {
        TextView,
        text = t("Apply to Both Modes"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 14,
        paddingTop = "8dp",
        paddingBottom = "4dp",
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        btn(t("CLEAR AND INSERT"), "#B45309", function()
          vibrate()
          settings.voiceInsertMode = "clear_and_insert"
          settings.enhanceInsertMode = "clear_and_insert"
          save("voice_insert_mode", "clear_and_insert")
          save("enhance_insert_mode", "clear_and_insert")
          refreshInsertRadios()
          speakAndVibrate(t("Applied Clear and Insert to both modes"))
        end, 1),
        btn(t("INSERT WITHOUT CLEARING"), "#0D9488", function()
          vibrate()
          settings.voiceInsertMode = "insert_without_clearing"
          settings.enhanceInsertMode = "insert_without_clearing"
          save("voice_insert_mode", "insert_without_clearing")
          save("enhance_insert_mode", "insert_without_clearing")
          refreshInsertRadios()
          speakAndVibrate(t("Applied Insert without Clearing to both modes"))
        end, 1),
      },
      {
        TextView,
        text = t("Voice Typing"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#FBBF24",
        textSize = 14,
        paddingTop = "14dp",
        paddingBottom = "4dp",
      },
      {
        RadioGroup,
        id = "rg_voice_insert_mode",
        orientation = RadioGroup.VERTICAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        {
          RadioButton,
          id = "rb_voice_clear",
          text = t("CLEAR AND INSERT"),
          textColor = "#FFFFFF",
          padding = "8dp",
          checked = (settings.voiceInsertMode == "clear_and_insert"),
          onClick = function()
            vibrate()
            settings.voiceInsertMode = "clear_and_insert"
            save("voice_insert_mode", "clear_and_insert")
            speakAndVibrate(t("Voice Typing set to Clear and Insert"))
          end,
        },
        {
          RadioButton,
          id = "rb_voice_append",
          text = t("INSERT WITHOUT CLEARING"),
          textColor = "#FFFFFF",
          padding = "8dp",
          checked = (settings.voiceInsertMode ~= "clear_and_insert"),
          onClick = function()
            vibrate()
            settings.voiceInsertMode = "insert_without_clearing"
            save("voice_insert_mode", "insert_without_clearing")
            speakAndVibrate(t("Voice Typing set to Insert without Clearing"))
          end,
        },
      },
      {
        TextView,
        text = t("Text Enhancement"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#FBBF24",
        textSize = 14,
        paddingTop = "14dp",
        paddingBottom = "4dp",
      },
      {
        RadioGroup,
        id = "rg_enhance_insert_mode",
        orientation = RadioGroup.VERTICAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        {
          RadioButton,
          id = "rb_enhance_clear",
          text = t("CLEAR AND INSERT"),
          textColor = "#FFFFFF",
          padding = "8dp",
          checked = (settings.enhanceInsertMode ~= "insert_without_clearing"),
          onClick = function()
            vibrate()
            settings.enhanceInsertMode = "clear_and_insert"
            save("enhance_insert_mode", "clear_and_insert")
            speakAndVibrate(t("Text Enhancement set to Clear and Insert"))
          end,
        },
        {
          RadioButton,
          id = "rb_enhance_append",
          text = t("INSERT WITHOUT CLEARING"),
          textColor = "#FFFFFF",
          padding = "8dp",
          checked = (settings.enhanceInsertMode == "insert_without_clearing"),
          onClick = function()
            vibrate()
            settings.enhanceInsertMode = "insert_without_clearing"
            save("enhance_insert_mode", "insert_without_clearing")
            speakAndVibrate(t("Text Enhancement set to Insert without Clearing"))
          end,
        },
      },
      btn(t("Back"), "#475569", function()
        vibrate()
        if insertModeDlg then
          pcall(function() insertModeDlg.dismiss() end)
          insertModeDlg = nil
        end
      end),
    },
  }

  insertModeDlg = dlgCreate(t("Insert into Field"), layout)
  refreshInsertRadios()
end

function showGeneralSettingsDialog()
  local newLineChoices = { t("nothing"), t("space"), t("new line") }
  local silenceLabels = { t("Standard (Default)"), t("Relaxed (3s)"), t("Long (5s)") }
  local silenceValues = { 0, 3000, 5000 }

  local customizeActionBtn = btn(t("Customize Action Menu"), "#0284C7", function()
    vibrate()
    showCustomizeActionMenuDialog()
  end)
  customizeActionBtn.id = "customize_action_menu_btn"
  customizeActionBtn.visibility = settings.useCustomMode and View.VISIBLE or View.GONE

  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      makeSwitchItem("use_continuous_voice_dictation_switch", "Continuous voice dictation", settings.useContinuousVoiceDictation),
      makeSwitchItem("use_custom_mode_switch", "Show actions menu instead of starting dictation", settings.useCustomMode),
      customizeActionBtn,
      makeSwitchItem("show_preview_switch", "Show Preview", settings.showPreview),
      {
        TextView,
        text = t("Show a preview window with the recognized text before inserting it."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#94A3B8",
        textSize = 12,
        paddingLeft = "12dp",
        paddingRight = "12dp",
        paddingBottom = "8dp",
      },
      makeSwitchItem("spoken_commands_switch", "Convert spoken formatting commands (new line, new paragraph)", settings.spokenCommands == true),
      btn(t("Insert into Field") .. " (" .. (settings.voiceInsertMode == "clear_and_insert" and t("Clear") or t("Append")) .. " / " .. (settings.enhanceInsertMode ~= "insert_without_clearing" and t("Clear") or t("Append")) .. ")", "#0F766E", function()
        vibrate()
        showInsertIntoFieldDialog()
      end),
      {
        TextView,
        text = t("What do you want to add in the last of the text"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "10dp",
      },
      {
        Spinner,
        id = "new_line_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        adapter = ArrayAdapter(service, android.R.layout.simple_spinner_item, newLineChoices),
        backgroundColor = "#FFFFFF",
      },
      {
        TextView,
        text = t("Voice Silence Timeout"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "10dp",
      },
      {
        Spinner,
        id = "speech_timeout_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        adapter = ArrayAdapter(service, android.R.layout.simple_spinner_item, silenceLabels),
        backgroundColor = "#FFFFFF",
      },
      makeSwitchItem("copy_to_clipboard_switch", "Copy result text to clipboard", settings.copyToClipboard),
      makeSwitchItem("auto_copy_textbox_unavailable_switch", "Copy result text when text box is unavailable", settings.autoCopyWhenTextBoxUnavailable),
      btn(t("Configuration of Opening Settings"), "#3F51B5", function()
        vibrate()
        showConfigurationDialog()
      end),
      btn(t("Back"), "#475569", function()
        vibrate()
        if subSettingsDlg then subSettingsDlg.dismiss() end
      end),
    },
  }
  subSettingsDlg = dlgCreate(t("General Settings"), layout)
  bindSettingSwitch(use_continuous_voice_dictation_switch, "useContinuousVoiceDictation", "use_continuous_voice_dictation", "Continuous voice dictation has been enabled", "Continuous voice dictation has been disabled")
  bindSettingSwitch(use_custom_mode_switch, "useCustomMode", "use_custom_mode", "Custom mode has been enabled", "Custom mode has been disabled", function(arg)
    pcall(function()
      if customize_action_menu_btn then
        customize_action_menu_btn.setVisibility(arg and View.VISIBLE or View.GONE)
      end
    end)
  end)
  bindSettingSwitch(show_preview_switch, "showPreview", "show_preview", "Show Preview enabled", "Show Preview disabled")
  bindSettingSwitch(spoken_commands_switch, "spokenCommands", "spoken_commands", "Spoken formatting commands enabled", "Spoken formatting commands disabled")
  bindSettingSwitch(copy_to_clipboard_switch, "copyToClipboard", "copy_to_clipboard", "Results will be copied to clipboard", "Results will not be copied to clipboard", function(arg)
    if arg and settings.autoCopyWhenTextBoxUnavailable then
      settings.autoCopyWhenTextBoxUnavailable = false
      save("auto_copy_when_textbox_unavailable", false)
      auto_copy_textbox_unavailable_switch.setChecked(false)
    end
  end)
  bindSettingSwitch(auto_copy_textbox_unavailable_switch, "autoCopyWhenTextBoxUnavailable", "auto_copy_when_textbox_unavailable", "Results will be copied to clipboard when text box unavailable", "Results will not be copied to clipboard when text box unavailable", function(arg)
    if arg and settings.copyToClipboard then
      settings.copyToClipboard = false
      save("copy_to_clipboard", false)
      copy_to_clipboard_switch.setChecked(false)
    end
  end)
  local nlIdx = ({ nothing = 0, space = 1, ["new line"] = 2 })[prefs.getString("new_line_option", "nothing")] or 0
  new_line_spinner.setSelection(nlIdx)
  new_line_spinner.setOnItemSelectedListener({
    onItemSelected = function(_, _, pos, _)
      save("new_line_option", ({ "nothing", "space", "new line" })[pos + 1])
    end,
  })
  local silIdx = ({ ["0"] = 0, ["3000"] = 1, ["5000"] = 2 })[tostring(tonumber(settings.speechTimeoutMs) or 0)] or 0
  speech_timeout_spinner.setSelection(silIdx)
  speech_timeout_spinner.setOnItemSelectedListener({
    onItemSelected = function(_, _, pos, _)
      local valMs = silenceValues[pos + 1] or 0
      settings.speechTimeoutMs = valMs
      save("speech_timeout_ms", tostring(valMs))
    end,
  })
end

function showLanguageSettingsDialog()
  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      {
        Button,
        id = "source_language_button",
        text = t("Selected source language:") .. " " .. settings.selectedLanguage,
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#16A34A",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        onClick = function()
          vibrate()
          showLangDialog(t("Selected Source Language"), settings.selectedLanguage, function(arg)
            settings.selectedLanguage = arg
            source_language_button.setText(t("Selected source language:") .. " " .. arg)
            save("selected_language", arg)
            addRecent(arg)
            updateTTS()
          end)
        end,
      },
      {
        Button,
        id = "target_language_button",
        text = t("Selected target language:") .. " " .. settings.selectedTargetLanguage,
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#EA580C",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        enabled = settings.translateText,
        onClick = function()
          vibrate()
          showLangDialog(t("Selected Target Language"), settings.selectedTargetLanguage, function(arg)
            settings.selectedTargetLanguage = arg
            target_language_button.setText(t("Selected target language:") .. " " .. arg)
            save("selected_target_language", arg)
            addRecent(arg)
            updateTTS()
          end)
        end,
      },
      btn(t("Swap Languages"), "#0284C7", function()
        vibrate()
        swapSourceTargetLanguages()
        source_language_button.setText(t("Selected source language:") .. " " .. settings.selectedLanguage)
        target_language_button.setText(t("Selected target language:") .. " " .. settings.selectedTargetLanguage)
      end),
      makeSwitchItem("translate_text_switch", "Translate result text", settings.translateText, settings.useAIMode),
      makeSwitchItem("multilingual_preserve_switch", "Preserve mixed languages naturally when enhancing", settings.multilingualPreserve == true, settings.useAIMode),
      btn(t("Back"), "#475569", function()
        vibrate()
        if subSettingsDlg then subSettingsDlg.dismiss() end
      end),
    },
  }
  subSettingsDlg = dlgCreate(t("Language & Translation Settings"), layout)
  target_language_button.setEnabled(settings.translateText)
  bindSettingSwitch(translate_text_switch, "translateText", "translate_text", "Text translation has been enabled", "Text translation has been disabled", function(arg)
    updateTTS()
    target_language_button.setEnabled(arg)
  end)
  bindSettingSwitch(multilingual_preserve_switch, "multilingualPreserve", "multilingual_preserve", "Mixed language preservation enabled", "Mixed language preservation disabled")
end

function showGlobalAIPersonaDialog()
  if personaDlg then
    pcall(function() personaDlg.dismiss() end)
    personaDlg = nil
  end
  personaDlg = dlgCreate(t("Global AI Persona / Rule"), {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "16dp",
      {
        TextView,
        text = t("Set a permanent instruction applied to all AI dictation, translation, and chat responses."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#CBD5E1",
        textSize = 13,
        paddingBottom = "10dp",
      },
      {
        EditText,
        id = "global_persona_input",
        text = settings.customAiPersona or "",
        hint = t("e.g., Always use UK English spelling and write numbers as digits"),
        layout_width = "fill",
        layout_height = "wrap_content",
        minLines = 3,
        maxLines = 8,
        singleLine = false,
        gravity = "top|left",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "12dp",
        textSize = 14,
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "14dp",
        btn(t("Save"), "#16A34A", function()
          vibrate()
          local val = trim(tostring((global_persona_input and global_persona_input.getText()) or ""))
          settings.customAiPersona = val
          save("custom_ai_persona", val)
          service.speak(val ~= "" and t("Global AI rule saved") or t("Global AI rule cleared"))
          if personaDlg then
            pcall(function() personaDlg.dismiss() end)
            personaDlg = nil
          end
        end, 1),
        btn(t("Clear"), "#D97706", function()
          vibrate()
          settings.customAiPersona = ""
          save("custom_ai_persona", "")
          pcall(function()
            if global_persona_input and global_persona_input.setText then
              global_persona_input.setText("")
            end
          end)
          service.speak(t("Global AI rule cleared"))
        end, 1),
        btn(t("Back"), "#475569", function()
          vibrate()
          if personaDlg then
            pcall(function() personaDlg.dismiss() end)
            personaDlg = nil
          end
        end, 1),
      },
    },
  })
end

function showAISettingsDialog()
  local modelList = getAIModelOptions()
  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      makeSwitchItem("use_ai_switch", "Use AI mode", settings.useAIMode),
      makeSwitchItem("use_custom_api_switch", "Use Custom API", settings.useCustomAPI),
      {
        TextView,
        id = "model_text",
        text = t("Selected AI model:"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "10dp",
      },
      {
        Spinner,
        id = "model_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      {
        Button,
        id = "refresh_models_button",
        text = t("Check AI Availability"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#0369A1",
        textColor = "#FFFFFF",
        padding = "10dp",
        allCaps = false,
        onClick = function()
          vibrate()
          service.speak(t("Checking AI availability..."))
          refreshDefaultAIModels(function(ok, _, provName, healthyCount, totalCount, details)
            if ok then
              service.speak(t("Quick Dictate Pro ready") .. " (" .. tostring(healthyCount) .. "/" .. tostring(totalCount) .. ")")
            else
              service.speak(t("Could not reach AI servers") .. " (" .. tostring(provName) .. ")")
            end
            showAIHealthDialog(details)
          end)
        end,
      },
      {
        TextView,
        id = "api_provider_credit_text",
        text = t("Provider: Quick Dictate Pro (Automatic Multi-Server Failover)"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#94A3B8",
        textSize = 12,
        padding = "8dp",
      },
      {
        Button,
        id = "configure_custom_api_button",
        text = t("Configure Custom API (URL, Key & Model)"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#D97706",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        enabled = settings.useCustomAPI,
        onClick = function()
          vibrate()
          showCustomAPIDialog()
        end,
      },
      {
        Button,
        id = "select_text_style_button",
        text = t("Text Style") .. ": " .. getTextStyleDisplayLabel(settings.selectedMode),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#0D9488",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        enabled = settings.useAIMode,
        onClick = function()
          vibrate()
          showTextStyleDialog(function(newLabel)
            pcall(function()
              if select_text_style_button then
                select_text_style_button.setText(t("Text Style") .. ": " .. tostring(newLabel))
              end
            end)
          end)
        end,
      },
      {
        Button,
        id = "app_style_rules_button",
        text = t("App Auto Style Rules"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#0F766E",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        enabled = settings.useAIMode,
        onClick = function()
          vibrate()
          showAppStyleRulesDialog()
        end,
      },
      {
        TextView,
        text = t("Rewrite Depth & Length"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "10dp",
      },
      {
        Spinner,
        id = "rewrite_depth_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      {
        Button,
        id = "global_ai_persona_button",
        text = t("Global AI Persona / Rule"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#1D4ED8",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        enabled = settings.useAIMode,
        onClick = function()
          vibrate()
          showGlobalAIPersonaDialog()
        end,
      },
      makeSwitchItem("apply_style_in_chat_switch", "Apply selected text style in Chat with AI", settings.applyStyleInChat == true, settings.useAIMode),
      makeSwitchItem("privacy_shield_switch", "Privacy Shield (Mask phone, email, OTP & card numbers before AI)", settings.privacyShield == true, settings.useAIMode),
      makeSwitchItem("short_reply_verbatim_switch", "Keep very short replies verbatim (under 5 words)", settings.shortReplyVerbatim == true, settings.useAIMode),
      makeSwitchItem("provide_context_switch", "Provide context for AI always", settings.provideContextForAI, settings.useAIMode),
      makeSwitchItem("add_emoji_switch", "Add Emojis to the result text", settings.addEmoji, settings.useAIMode),
      makeSwitchItem("smart_emoji_guard_switch", "Skip forced emojis in Formal, Academic & Objective styles", settings.smartEmojiGuard ~= false, settings.useAIMode and settings.addEmoji),
      makeSwitchItem("selective_emoji_switch", "Suggest related emojis from the text before inserting into the text box", settings.selectiveEmojiMode, settings.useAIMode and settings.addEmoji),
      btn(t("Back"), "#475569", function()
        vibrate()
        if subSettingsDlg then subSettingsDlg.dismiss() end
      end),
    },
  }
  subSettingsDlg = dlgCreate(t("AI & Model Settings"), layout)
  model_spinner.adapter = ArrayAdapter(service, android.R.layout.simple_spinner_item, modelList)
  local selectedIdx = 0
  for i, m in ipairs(modelList) do
    if m == settings.selectedModel then
      selectedIdx = i - 1
      break
    end
  end
  model_spinner.setSelection(selectedIdx)
  model_spinner.setOnItemSelectedListener({
    onItemSelected = function(_, _, pos, _)
      local picked = modelList[pos + 1]
      if picked then
        settings.selectedModel = picked
        save("selected_model", picked)
      end
    end,
  })
  local function updateProviderVis(customOn)
    local defVis = customOn and View.GONE or View.VISIBLE
    local cusVis = customOn and View.VISIBLE or View.GONE
    model_text.setVisibility(defVis)
    model_spinner.setVisibility(defVis)
    refresh_models_button.setVisibility(defVis)
    api_provider_credit_text.setVisibility(defVis)
    configure_custom_api_button.setEnabled(customOn)
    configure_custom_api_button.setVisibility(cusVis)
  end
  updateProviderVis(settings.useCustomAPI)

  local depthLabels = {}
  local selectedDepthIdx = 0
  local curDepth = normalizeRewriteDepth(settings.rewriteDepth)
  for i, opt in ipairs(REWRITE_DEPTH_OPTIONS) do
    table.insert(depthLabels, t(opt.label))
    if opt.id == curDepth then
      selectedDepthIdx = i - 1
    end
  end
  rewrite_depth_spinner.adapter = ArrayAdapter(service, android.R.layout.simple_spinner_item, depthLabels)
  rewrite_depth_spinner.setSelection(selectedDepthIdx)
  rewrite_depth_spinner.setEnabled(settings.useAIMode)
  rewrite_depth_spinner.setOnItemSelectedListener({
    onItemSelected = function(_, _, pos, _)
      local picked = REWRITE_DEPTH_OPTIONS[pos + 1]
      if picked then
        settings.rewriteDepth = picked.id
        save("rewrite_depth", picked.id)
      end
    end,
  })

  bindSettingSwitch(use_custom_api_switch, "useCustomAPI", "use_custom_api", "Custom API mode has been enabled", "Quick Dictate Pro default mode has been enabled", function(arg)
    updateProviderVis(arg)
  end)
  bindSettingSwitch(use_ai_switch, "useAIMode", "use_ai_mode", "AI mode has been enabled", "AI mode has been disabled", function(arg)
    add_emoji_switch.setEnabled(arg)
    provide_context_switch.setEnabled(arg)
    if select_text_style_button then
      select_text_style_button.setEnabled(arg)
    end
    if app_style_rules_button then
      app_style_rules_button.setEnabled(arg)
    end
    if rewrite_depth_spinner then
      rewrite_depth_spinner.setEnabled(arg)
    end
    if apply_style_in_chat_switch then
      apply_style_in_chat_switch.setEnabled(arg)
    end
    if privacy_shield_switch then
      privacy_shield_switch.setEnabled(arg)
    end
    if short_reply_verbatim_switch then
      short_reply_verbatim_switch.setEnabled(arg)
    end
    if global_ai_persona_button then
      global_ai_persona_button.setEnabled(arg)
    end
    if smart_emoji_guard_switch then
      smart_emoji_guard_switch.setEnabled(arg and settings.addEmoji)
    end
    if selective_emoji_switch then
      selective_emoji_switch.setEnabled(arg and settings.addEmoji)
    end
  end)
  bindSettingSwitch(apply_style_in_chat_switch, "applyStyleInChat", "apply_style_in_chat", "Text style will be applied in Chat", "Text style disabled in Chat")
  bindSettingSwitch(provide_context_switch, "provideContextForAI", "provide_context_for_ai", "Context for AI has been enabled", "Context for AI has been disabled")
  bindSettingSwitch(add_emoji_switch, "addEmoji", "add_emoji", "Emoji mode has been enabled", "Emoji mode has been disabled", function(arg)
    if selective_emoji_switch then
      selective_emoji_switch.setEnabled(settings.useAIMode and arg)
    end
    if smart_emoji_guard_switch then
      smart_emoji_guard_switch.setEnabled(settings.useAIMode and arg)
    end
  end)
  bindSettingSwitch(smart_emoji_guard_switch, "smartEmojiGuard", "smart_emoji_guard", "Formal emoji protection enabled", "Formal emoji protection disabled")
  bindSettingSwitch(selective_emoji_switch, "selectiveEmojiMode", "selective_emoji_mode", "Emoji suggestion dialog will now appear before text insertion", "Emoji suggestion dialog has been disabled")
  bindSettingSwitch(privacy_shield_switch, "privacyShield", "privacy_shield", "Privacy Shield enabled", "Privacy Shield disabled")
  bindSettingSwitch(short_reply_verbatim_switch, "shortReplyVerbatim", "short_reply_verbatim", "Short reply verbatim mode enabled", "Short reply verbatim mode disabled")
end

function showFeedbackUISettingsDialog()
  local langList = {}
  for k, _ in pairs(uiLanguages) do
    table.insert(langList, k)
  end
  table.sort(langList, function(a, b)
    return string.lower(a) < string.lower(b)
  end)

  local rateLabels = { t("Slow (0.75x)"), t("Normal (1.0x)"), t("Fast (1.25x)"), t("Very Fast (1.5x)"), t("Ultra Fast (1.8x)") }
  local rateValues = { "0.75", "1.0", "1.25", "1.5", "1.8" }
  local pitchLabels = { t("Low (0.8x)"), t("Normal (1.0x)"), t("High (1.2x)") }
  local pitchValues = { "0.8", "1.0", "1.2" }

  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      makeSwitchItem("announce_tts_switch", "Announce the text after inserting into the text box", settings.announceTTS),
      {
        TextView,
        text = t("TTS Speech Speed"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "8dp",
      },
      {
        Spinner,
        id = "tts_rate_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      {
        TextView,
        text = t("TTS Voice Pitch"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "8dp",
      },
      {
        Spinner,
        id = "tts_pitch_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      makeSwitchItem("vibrate_on_start_end_switch", "Vibrate on Start and End", settings.vibrateOnStartEnd),
      makeSwitchItem("play_sound_switch", "Play sound at the beginning and end of dictation", settings.playSound),
      makeSwitchItem("play_settings_sound_switch", "Play sound when opening settings", settings.playSettingsSound),
      {
        TextView,
        text = t("Select user interface language"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "10dp",
      },
      {
        Spinner,
        id = "ui_language_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      btn(t("Back"), "#475569", function()
        vibrate()
        if subSettingsDlg then subSettingsDlg.dismiss() end
      end),
    },
  }
  subSettingsDlg = dlgCreate(t("Feedback, Sound & UI Settings"), layout)
  bindSettingSwitch(announce_tts_switch, "announceTTS", "announce_tts", "TTS announcement has been enabled", "TTS announcement has been disabled")
  bindSettingSwitch(vibrate_on_start_end_switch, "vibrateOnStartEnd", "vibrate_on_start_end", "Vibration on start and end has been enabled", "Vibration on start and end has been disabled")
  bindSettingSwitch(play_sound_switch, "playSound", "play_sound", "Sound feedback has been enabled", "Sound feedback has been disabled")
  bindSettingSwitch(play_settings_sound_switch, "playSettingsSound", "play_settings_sound", "Settings opening sound has been enabled", "Settings opening sound has been disabled")

  tts_rate_spinner.adapter = ArrayAdapter(service, android.R.layout.simple_spinner_item, rateLabels)
  local rIdx = 1
  local curRate = string.format("%.2g", tonumber(settings.ttsSpeechRate) or 1.0)
  for i, rv in ipairs(rateValues) do
    if tonumber(rv) == tonumber(curRate) then
      rIdx = i - 1
      break
    end
  end
  tts_rate_spinner.setSelection(rIdx)
  tts_rate_spinner.setOnItemSelectedListener({
    onItemSelected = function(_, _, pos, _)
      local v = rateValues[pos + 1] or "1.0"
      settings.ttsSpeechRate = tonumber(v) or 1.0
      save("tts_speech_rate", v)
      updateTTS()
    end,
  })

  tts_pitch_spinner.adapter = ArrayAdapter(service, android.R.layout.simple_spinner_item, pitchLabels)
  local pIdx = 1
  local curPitch = tonumber(settings.ttsPitch) or 1.0
  for i, pv in ipairs(pitchValues) do
    if tonumber(pv) == curPitch then
      pIdx = i - 1
      break
    end
  end
  tts_pitch_spinner.setSelection(pIdx)
  tts_pitch_spinner.setOnItemSelectedListener({
    onItemSelected = function(_, _, pos, _)
      local v = pitchValues[pos + 1] or "1.0"
      settings.ttsPitch = tonumber(v) or 1.0
      save("tts_pitch", v)
      updateTTS()
    end,
  })

  ui_language_spinner.adapter = ArrayAdapter(service, android.R.layout.simple_spinner_item, langList)
  for i, dispName in ipairs(langList) do
    if uiLanguages[dispName] == settings.currentUILang then
      ui_language_spinner.setSelection(i - 1)
      break
    end
  end
  ui_language_spinner.setOnItemSelectedListener({
    onItemSelected = function(_, _, pos, _)
      local picked = uiLanguages[langList[pos + 1]]
      if picked and picked ~= settings.currentUILang then
        setUILanguage(picked)
        vibrate()
        service.postSpeak(200, t("UI language changed"))
        task(400, function()
          pcall(function() if subSettingsDlg then subSettingsDlg.dismiss() end end)
          pcall(function() if settingsMainDlg then settingsMainDlg.dismiss() end end)
          showSettings()
          showFeedbackUISettingsDialog()
        end)
      end
    end,
  })
end

function showToolsBackupDialog()
  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      btn(t("Chat with AI"), "#16A34A", function()
        vibrate()
        safeChatDialog()
      end),
      btn(t("Dictation History & Undo"), "#B45309", function()
        vibrate()
        showHistoryDialog()
      end),
      btn(t("Quick Presets"), "#7C3AED", function()
        vibrate()
        showPresetsDialog()
      end),
      btn(t("Word Dictionary"), "#795548", function()
        vibrate()
        showWordDictionaryDialog()
      end),
      btn(t("Voice Snippets"), "#0F766E", function()
        vibrate()
        showVoiceSnippetsDialog()
      end),
      btn(t("Dictation Statistics"), "#0369A1", function()
        vibrate()
        showDictationStatsDialog()
      end),
      btn(t("Backup and Restore"), "#475569", function()
        vibrate()
        showBackupRestoreDialog()
      end),
      btn(t("Updates & What's New"), "#0284C7", function()
        vibrate()
        showUpdateAndWhatsNewDialog()
      end),
      btn(t("Help & Guide"), "#0369A1", function()
        vibrate()
        if type(showHelpCenterDialog) == "function" then
          showHelpCenterDialog()
        end
      end),
      btn(t("Back"), "#475569", function()
        vibrate()
        if subSettingsDlg then subSettingsDlg.dismiss() end
      end),
    },
  }
  subSettingsDlg = dlgCreate(t("Tools, Dictionary & Backup"), layout)
end

function showSettings()
  loadRecent()
  local function loadServerMessage(shouldSpeak)
    if shouldSpeak then
      service.speak(t("Please wait. . , loading server message..."))
    end
    pcall(function()
      if messageText then
        messageText.setText(t("Loading server message..."))
        messageText.setVisibility(View.VISIBLE)
      end
      if server_message_button then
        server_message_button.setText(t("Hide Server Message"))
      end
      if server_message_refresh_button then
        server_message_refresh_button.setVisibility(View.VISIBLE)
      end
    end)
    local url = "https://raw.githubusercontent.com/sandeepghimeere46-code/quick-ai-dictation-server/main/message.json?t=" .. tostring(os.time())
    Http.get(url, function(code, body)
      if code == 200 and body then
        pcall(function()
          local dec = cjson.decode(body)
          if dec and dec.message and trim(dec.message) ~= "" then
            if messageText then
              messageText.setText(dec.message)
              messageText.setVisibility(View.VISIBLE)
            end
            if server_message_button then
              server_message_button.setText(t("Hide Server Message"))
            end
            if server_message_refresh_button then
              server_message_refresh_button.setVisibility(View.VISIBLE)
            end
            if shouldSpeak then
              service.postSpeak(200, dec.message)
            end
          else
            if messageText then
              messageText.setText(t("No server message available"))
              messageText.setVisibility(View.VISIBLE)
            end
            if shouldSpeak then
              service.speak(t("No server message available"))
            end
          end
        end)
      else
        pcall(function()
          if messageText then
            messageText.setText(t("Failed to fetch server message"))
            messageText.setVisibility(View.VISIBLE)
          end
        end)
        if shouldSpeak then
          service.speak(t("Failed to fetch server message"))
        end
      end
    end)
  end

  local searchEntries = {
    { label = t("General Settings"), keys = "general dictation continuous actions menu clipboard space new line append opening silence timeout", open = function() showGeneralSettingsDialog() end },
    { label = t("Continuous voice dictation") .. " -> " .. t("General Settings"), keys = "continuous voice dictation auto listen hands free", open = function() showGeneralSettingsDialog() end },
    { label = t("Voice Silence Timeout") .. " -> " .. t("General Settings"), keys = "voice silence timeout delay pause wait", open = function() showGeneralSettingsDialog() end },
    { label = t("Show actions menu instead of starting dictation") .. " -> " .. t("General Settings"), keys = "actions menu custom mode start dictation", open = function() showGeneralSettingsDialog() end },
    { label = t("Show Preview") .. " -> " .. t("General Settings"), keys = "show preview transcription edit words characters insert redictate before inserting", open = function() showGeneralSettingsDialog() end },
    { label = t("Insert into Field") .. " -> " .. t("General Settings"), keys = "insert into field clear and insert without clearing voice typing text enhancement mode", open = function() showInsertIntoFieldDialog() end },
    { label = t("What do you want to add in the last of the text") .. " -> " .. t("General Settings"), keys = "append end nothing space new line newline", open = function() showGeneralSettingsDialog() end },
    { label = t("Copy result text to clipboard") .. " -> " .. t("General Settings"), keys = "copy clipboard auto unavailable textbox", open = function() showGeneralSettingsDialog() end },
    { label = t("Customize Action Menu") .. " -> " .. t("General Settings"), keys = "customize action menu reorder hide show toggle rename dictation enhance chat settings history presets", open = function() showCustomizeActionMenuDialog() end },
    { label = t("Configuration of Opening Settings"), keys = "configuration opening trigger double tap focus textbox", open = function() showConfigurationDialog() end },
    { label = t("Language & Translation Settings"), keys = "language translation source target swap", open = function() showLanguageSettingsDialog() end },
    { label = t("Selected Source Language") .. " -> " .. t("Language & Translation Settings"), keys = "source language speech input voice", open = function() showLanguageSettingsDialog() end },
    { label = t("Selected Target Language") .. " -> " .. t("Language & Translation Settings"), keys = "target language translate result", open = function() showLanguageSettingsDialog() end },
    { label = t("Swap Languages") .. " -> " .. t("Language & Translation Settings"), keys = "swap switch languages", open = function() showLanguageSettingsDialog() end },
    { label = t("AI & Model Settings"), keys = "ai model quick dictate pro fallback provider style context emoji", open = function() showAISettingsDialog() end },
    { label = t("Use AI mode") .. " -> " .. t("AI & Model Settings"), keys = "use ai mode enable disable", open = function() showAISettingsDialog() end },
    { label = t("Selected AI model:") .. " -> " .. t("AI & Model Settings"), keys = "model quick dictate pro fast smart auto", open = function() showAISettingsDialog() end },
    { label = t("Custom API Configuration"), keys = "custom api key base url model fallback secondary test", open = function() showCustomAPIDialog() end },
    { label = t("Selected mode for text style.") .. " -> " .. t("AI & Model Settings"), keys = "text style mode normal professional friendly formal casual concise detailed persuasive creative academic polite poetic humorous sarcastic objective empathetic direct elegant simplistic inspirational dramatic polish telegram custom", open = function() showTextStyleDialog() end },
    { label = t("Apply selected text style in Chat with AI") .. " -> " .. t("AI & Model Settings"), keys = "chat style apply text style", open = function() showAISettingsDialog() end },
    { label = t("Custom Style") .. " -> " .. t("AI & Model Settings"), keys = "custom text style prompt library edit", open = function() showCustomStyleEditorDialog() end },
    { label = t("App Auto Style Rules") .. " -> " .. t("AI & Model Settings"), keys = "app auto style rules package whatsapp telegram gmail per app", open = function() showAppStyleRulesDialog() end },
    { label = t("Global AI Persona / Rule") .. " -> " .. t("AI & Model Settings"), keys = "global ai persona rule custom instruction prompt permanent", open = function() showGlobalAIPersonaDialog() end },
    { label = t("Rewrite Depth & Length") .. " -> " .. t("AI & Model Settings"), keys = "rewrite depth length minimal grammar shorter detailed expand", open = function() showAISettingsDialog() end },
    { label = t("Convert spoken formatting commands (new line, new paragraph)") .. " -> " .. t("General Settings"), keys = "spoken commands new line paragraph scratch that delete last word voice undo", open = function() showGeneralSettingsDialog() end },
    { label = t("Quick Presets") .. " -> " .. t("Tools, Dictionary & Backup"), keys = "preset profile bundle save switch edit quick preset", open = function() showPresetsDialog() end },
    { label = t("Dictation History & Undo") .. " -> " .. t("Tools, Dictionary & Backup"), keys = "history undo raw restyle log recent", open = function() showHistoryDialog() end },
    { label = t("Voice Snippets") .. " -> " .. t("Tools, Dictionary & Backup"), keys = "voice snippets expansion trigger shortcut expand text", open = function() showVoiceSnippetsDialog() end },
    { label = t("Dictation Statistics") .. " -> " .. t("Tools, Dictionary & Backup"), keys = "statistics dashboard count words characters dictations styles", open = function() showDictationStatsDialog() end },
    { label = t("Provide context for AI always") .. " -> " .. t("AI & Model Settings"), keys = "provide context ai prompt always", open = function() showAISettingsDialog() end },
    { label = t("Add Emojis to the result text") .. " -> " .. t("AI & Model Settings"), keys = "emoji suggest selective add emojis guard", open = function() showAISettingsDialog() end },
    { label = t("Feedback, Sound & UI Settings"), keys = "feedback tts announce speak vibrate sound audio ui language rate speed pitch", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Announce the text after inserting into the text box") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "tts announce speak insert speed rate pitch", open = function() showFeedbackUISettingsDialog() end },
    { label = t("TTS Speech Speed") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "tts speech speed rate slow fast voice", open = function() showFeedbackUISettingsDialog() end },
    { label = t("TTS Voice Pitch") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "tts voice pitch low high tone", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Vibrate on Start and End") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "vibrate vibration start end haptic", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Play sound at the beginning and end of dictation") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "sound play audio dictation settings", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Select user interface language") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "ui user interface language app language english hindi nepali spanish arabic", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Tools, Dictionary & Backup"), keys = "tools chat dictionary backup restore history presets", open = function() showToolsBackupDialog() end },
    { label = t("Chat with AI"), keys = "chat ai ask chatgpt conversation multi turn insert", open = function() safeChatDialog() end },
    { label = t("Word Dictionary"), keys = "word dictionary replace add vocabulary", open = function() showWordDictionaryDialog() end },
    { label = t("Enhance Clipboard Text") .. " -> " .. t("Customize Action Menu"), keys = "clipboard enhance translate directly copy polish", open = function() showCustomizeActionMenuDialog() end },
    { label = t("Spoken AI Instruction") .. " -> " .. t("Customize Action Menu"), keys = "spoken ai instruction voice command edit box", open = function() showCustomizeActionMenuDialog() end },
    { label = t("Proofread Text Box") .. " -> " .. t("Customize Action Menu"), keys = "proofread readback tts listen edit text box", open = function() showCustomizeActionMenuDialog() end },
    { label = t("Contextual Smart Reply") .. " -> " .. t("Customize Action Menu"), keys = "smart reply context clipboard draft response", open = function() showCustomizeActionMenuDialog() end },
    { label = t("Privacy Shield (Mask phone, email, OTP & card numbers before AI)") .. " -> " .. t("AI & Model Settings"), keys = "privacy shield mask phone email otp card sensitive", open = function() showAISettingsDialog() end },
    { label = t("Keep very short replies verbatim (under 5 words)") .. " -> " .. t("AI & Model Settings"), keys = "short reply verbatim quick threshold", open = function() showAISettingsDialog() end },
    { label = t("Preserve mixed languages naturally when enhancing") .. " -> " .. t("Language & Translation Settings"), keys = "multilingual mixed code switch preserve", open = function() showLanguageSettingsDialog() end },
    { label = t("Backup and Restore"), keys = "backup restore json export import share history", open = function() showBackupRestoreDialog() end },
    { label = t("Updates & What's New"), keys = "update updater check latest version whats new changelog download auto", open = function() showUpdateAndWhatsNewDialog() end },
    { label = t("Help & Guide"), keys = "help guide documentation welcome manual tutorial instructions every option", open = function() if type(showHelpCenterDialog) == "function" then showHelpCenterDialog() end end },
    { label = t("View Welcome Screen") .. " -> " .. t("Help & Guide"), keys = "welcome screen first time tour setup intro", open = function() if type(showWelcomeDialog) == "function" then showWelcomeDialog(false) end end },
    { label = t("Developers"), keys = "developer sandeep ghimeere nepal copyright telegram whatsapp email contact channel", open = function() showDevelopersDialog() end },
    { label = t("Reset Settings"), keys = "reset clear default factory settings", open = function() showConfirmationDialog() end },
  }

  if type(loadWorkflowPresets) == "function" then
    for _, presetEntry in ipairs(loadWorkflowPresets()) do
      local pRef = presetEntry
      table.insert(searchEntries, {
        label = t("Quick Presets") .. ": " .. tostring(pRef.name),
        keys = "preset " .. tostring(pRef.name) .. " " .. tostring(pRef.selectedMode or ""),
        open = function()
          if type(applyWorkflowPreset) == "function" then
            applyWorkflowPreset(pRef)
            service.speak(t("Preset applied") .. ": " .. tostring(pRef.name))
          end
        end,
      })
    end
  end
  for trig, expVal in pairs(loadVoiceSnippets()) do
    local tName = tostring(trig)
    table.insert(searchEntries, {
      label = t("Voice Snippets") .. ": " .. tName,
      keys = "snippet " .. tName .. " " .. tostring(expVal or ""),
      open = function() showVoiceSnippetsDialog() end,
    })
  end
  if type(loadAppStyleRules) == "function" then
    for _, ruleEntry in ipairs(loadAppStyleRules()) do
      table.insert(searchEntries, {
        label = t("App Auto Style Rules") .. ": " .. tostring(ruleEntry.appName or ruleEntry.packageName),
        keys = "app rule " .. tostring(ruleEntry.appName or "") .. " " .. tostring(ruleEntry.packageName or ""),
        open = function() showAppStyleRulesDialog() end,
      })
    end
  end

  local searchSlotWidgets = {}
  for i = 1, 15 do
    searchSlotWidgets[i] = {
      Button,
      id = "search_res_" .. i,
      text = "",
      layout_width = "fill",
      layout_height = "wrap_content",
      backgroundColor = "#1D4ED8",
      textColor = "#FFFFFF",
      padding = "11dp",
      allCaps = false,
      visibility = View.GONE,
    }
  end

  local menuLayout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      {
        TextView,
        text = "Quick AI Dictation",
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 17,
        padding = "8dp",
      },
      {
        Button,
        id = "update_available_banner",
        text = t("Update Available! Tap for What's New & One-Tap Update"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#059669",
        textColor = "#FFFFFF",
        padding = "10dp",
        allCaps = false,
        visibility = View.GONE,
      },
      {
        TextView,
        id = "messageText",
        text = "",
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        textSize = 14,
        padding = "12dp",
        singleLine = false,
        maxLines = 40,
        visibility = View.GONE,
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginBottom = "8dp",
        {
          Button,
          id = "server_message_button",
          text = t("View Server Message"),
          layout_width = "0dp",
          layout_height = "wrap_content",
          layout_weight = 1,
          backgroundColor = "#D97706",
          textColor = "#FFFFFF",
          padding = "10dp",
          allCaps = false,
          onClick = function()
            vibrate()
            if messageText.getVisibility() == View.VISIBLE then
              messageText.setVisibility(View.GONE)
              if server_message_refresh_button then
                server_message_refresh_button.setVisibility(View.GONE)
              end
              server_message_button.setText(t("View Server Message"))
            else
              loadServerMessage(true)
            end
          end,
        },
        {
          Button,
          id = "server_message_refresh_button",
          text = t("Refresh"),
          layout_width = "0dp",
          layout_height = "wrap_content",
          layout_weight = 1,
          backgroundColor = "#0369A1",
          textColor = "#FFFFFF",
          padding = "10dp",
          allCaps = false,
          visibility = View.GONE,
          onClick = function()
            vibrate()
            loadServerMessage(true)
          end,
        },
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginBottom = "8dp",
        {
          EditText,
          id = "settings_search_input",
          hint = t("Search settings..."),
          layout_width = "0dp",
          layout_height = "wrap_content",
          layout_weight = 1,
          backgroundColor = "#1E293B",
          textColor = "#FFFFFF",
          hintTextColor = "#94A3B8",
          textSize = 13,
          padding = "10dp",
          singleLine = true,
        },
        {
          Button,
          id = "settings_search_clear_btn",
          text = t("Clear"),
          layout_width = "wrap_content",
          layout_height = "wrap_content",
          backgroundColor = "#475569",
          textColor = "#FFFFFF",
          padding = "10dp",
          allCaps = false,
          visibility = View.GONE,
          onClick = function()
            vibrate()
            settings_search_input.setText("")
          end,
        },
      },
      {
        LinearLayout,
        id = "settings_search_results_box",
        orientation = LinearLayout.VERTICAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        visibility = View.GONE,
        searchSlotWidgets[1],
        searchSlotWidgets[2],
        searchSlotWidgets[3],
        searchSlotWidgets[4],
        searchSlotWidgets[5],
        searchSlotWidgets[6],
        searchSlotWidgets[7],
        searchSlotWidgets[8],
        searchSlotWidgets[9],
        searchSlotWidgets[10],
        searchSlotWidgets[11],
        searchSlotWidgets[12],
        searchSlotWidgets[13],
        searchSlotWidgets[14],
        searchSlotWidgets[15],
        {
          TextView,
          id = "search_more_results_text",
          text = t("Showing first 15 matches. Type more to narrow results."),
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#FBBF24",
          textSize = 12,
          padding = "6dp",
          visibility = View.GONE,
        },
        {
          TextView,
          id = "search_no_results_text",
          text = t("No matching settings found"),
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#94A3B8",
          textSize = 13,
          padding = "10dp",
          visibility = View.GONE,
        },
      },
      {
        LinearLayout,
        id = "settings_categories_box",
        orientation = LinearLayout.VERTICAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        btn(t("General Settings"), "#2563EB", function()
          vibrate()
          showGeneralSettingsDialog()
        end),
        btn(t("Language & Translation Settings"), "#0D9488", function()
          vibrate()
          showLanguageSettingsDialog()
        end),
        btn(t("AI & Model Settings"), "#7C3AED", function()
          vibrate()
          showAISettingsDialog()
        end),
        btn(t("Feedback, Sound & UI Settings"), "#D97706", function()
          vibrate()
          showFeedbackUISettingsDialog()
        end),
        btn(t("Tools, Dictionary & Backup"), "#0284C7", function()
          vibrate()
          showToolsBackupDialog()
        end),
        btn(t("Help & Guide"), "#0F766E", function()
          vibrate()
          if type(showHelpCenterDialog) == "function" then
            showHelpCenterDialog()
          end
        end),
        btn(t("Developers"), "#16A34A", function()
          vibrate()
          showDevelopersDialog()
        end),
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "8dp",
        btn(t("Reset Settings"), "#DC2626", function()
          vibrate()
          showConfirmationDialog()
        end, 1),
        btn(t("Back"), "#475569", function()
          vibrate()
          if settingsMainDlg then settingsMainDlg.dismiss() end
        end, 1),
      },
    },
  }
  settingsMainDlg = dlgCreate("Quick AI Dictation", menuLayout)
  if settings_search_input then
    settings_search_input.addTextChangedListener({
      onTextChanged = function(seq)
        local q = trim(tostring(seq or "")):lower()
        if q == "" then
          pcall(function()
            if settings_search_clear_btn then settings_search_clear_btn.setVisibility(View.GONE) end
            if settings_search_results_box then settings_search_results_box.setVisibility(View.GONE) end
            if settings_categories_box then settings_categories_box.setVisibility(View.VISIBLE) end
          end)
          return
        end
        local matches = {}
        local totalMatches = 0
        for _, entry in ipairs(searchEntries) do
          local hay = (tostring(entry.label) .. " " .. tostring(entry.keys)):lower()
          if string.find(hay, q, 1, true) then
            totalMatches = totalMatches + 1
            if #matches < 15 then
              table.insert(matches, entry)
            end
          end
        end
        local hasMore = totalMatches > 15
        pcall(function()
          if settings_search_clear_btn then settings_search_clear_btn.setVisibility(View.VISIBLE) end
          if settings_categories_box then settings_categories_box.setVisibility(View.GONE) end
          if settings_search_results_box then settings_search_results_box.setVisibility(View.VISIBLE) end
          for i = 1, 15 do
            local btnView = _G["search_res_" .. i]
            local m = matches[i]
            if btnView then
              if m then
                btnView.setText(m.label)
                btnView.setVisibility(View.VISIBLE)
                btnView.setOnClickListener({
                  onClick = function()
                    vibrate()
                    m.open()
                  end,
                })
              else
                btnView.setVisibility(View.GONE)
              end
            end
          end
          if search_more_results_text then
            search_more_results_text.setText(t("Showing first 15 matches. Type more to narrow results.") .. " (" .. tostring(totalMatches) .. ")")
            search_more_results_text.setVisibility(hasMore and View.VISIBLE or View.GONE)
          end
          if search_no_results_text then
            search_no_results_text.setVisibility((#matches == 0) and View.VISIBLE or View.GONE)
          end
        end)
      end,
    })
  end
  if settings.autoCheckUpdates then
    fetchUpdateManifest(function(ok, dec, _)
      if ok and dec and (tonumber(dec.version_code) or 0) > getLocalVersionCode() then
        pcall(function()
          if update_available_banner then
            update_available_banner.setText(t("Update Available! Tap to Update") .. " (v" .. tostring(dec.version or dec.version_code) .. ")")
            update_available_banner.setVisibility(View.VISIBLE)
            update_available_banner.setOnClickListener({
              onClick = function()
                vibrate()
                showUpdateAndWhatsNewDialog(dec)
              end,
            })
          end
        end)
        service.postSpeak(250, t("New update available for Quick AI Dictation"))
      end
    end)
  end
end

function showConfigurationDialog()
  openingConfigDlg = dlgCreate(t("Configuration of Opening Settings"), {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#3F51B5",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "20dp",
      {
        RadioGroup,
        id = "config_radio_group",
        layout_width = "fill",
        layout_height = "wrap_content",
        orientation = LinearLayout.VERTICAL,
        {
          RadioButton,
          id = "text_box_not_available",
          text = t("When the text box is not available on the screen, apply the extension"),
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#FFFFFF",
          textSize = 14,
          padding = "10dp",
          onClick = function() vibrate() end,
        },
        {
          RadioButton,
          id = "text_box_available_double_tap",
          text = t("When the text box is available on the screen, apply the extension twice quickly within three seconds"),
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#FFFFFF",
          textSize = 14,
          padding = "10dp",
          onClick = function() vibrate() end,
        },
        {
          RadioButton,
          id = "focus_not_on_text_box",
          text = t("When the focus is not on the text box"),
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#FFFFFF",
          textSize = 14,
          padding = "10dp",
          onClick = function() vibrate() end,
        },
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "20dp",
        btn(t("Save"), "#4CAF50", function()
          vibrate()
          local checkedId = config_radio_group.getCheckedRadioButtonId()
          local mode = "text_box_not_available"
          if checkedId == text_box_not_available.getId() then
            mode = "text_box_not_available"
          elseif checkedId == text_box_available_double_tap.getId() then
            mode = "text_box_available_double_tap"
          elseif checkedId == focus_not_on_text_box.getId() then
            mode = "focus_not_on_text_box"
          end
          settings.openingConfiguration = mode
          save("opening_configuration", mode)
          service.speak(t("Configuration saved successfully"))
          openingConfigDlg.dismiss()
        end, 1),
        btn(t("Back"), "#475569", function()
          vibrate()
          openingConfigDlg.dismiss()
        end, 1),
      },
    },
  })
  if settings.openingConfiguration == "text_box_not_available" then
    text_box_not_available.setChecked(true)
  elseif settings.openingConfiguration == "text_box_available_double_tap" then
    text_box_available_double_tap.setChecked(true)
  elseif settings.openingConfiguration == "focus_not_on_text_box" then
    focus_not_on_text_box.setChecked(true)
  else
    text_box_not_available.setChecked(true)
  end
end

function backupSettings(isAutoPreUpdate)
  ensureDirExists(dataDir)
  local exportData = {}
  for k, val in pairs(settings) do
    exportData[k] = val
  end
  exportData.new_line_option = prefs.getString("new_line_option", "nothing")
  exportData.recent_languages = table.concat(recentLanguages, ",")
  exportData.word_dictionary = wordDict
  exportData.custom_action_menu_json = prefs.getString("custom_action_menu_json", settings.customActionMenuJson or "")
  exportData.custom_styles_json = prefs.getString("custom_styles_json", settings.customStylesJson or "")
  exportData.saved_profiles_json = prefs.getString("saved_profiles_json", settings.savedProfilesJson or "")
  exportData.app_style_rules_json = prefs.getString("app_style_rules_json", settings.appStyleRulesJson or "")
  exportData.custom_ai_persona = prefs.getString("custom_ai_persona", settings.customAiPersona or "")
  exportData.voice_snippets_json = prefs.getString("voice_snippets_json", settings.voiceSnippetsJson or "")
  exportData.dictation_stats_json = prefs.getString("dictation_stats_json", settings.dictationStatsJson or "")
  exportData.include_history_in_backup = (settings.includeHistoryInBackup == true)
  exportData.privacy_shield = (settings.privacyShield == true)
  exportData.short_reply_verbatim = (settings.shortReplyVerbatim == true)
  exportData.multilingual_preserve = (settings.multilingualPreserve == true)
  if settings.includeHistoryInBackup == true then
    if type(loadDictationHistory) == "function" then
      local okH, hList = pcall(loadDictationHistory)
      if okH and type(hList) == "table" then
        exportData.dictation_history = hList
      end
    end
    if type(loadChatHistoryFromDisk) == "function" then
      local okC, msgs, lRep, lUsr = pcall(loadChatHistoryFromDisk)
      if okC and type(msgs) == "table" then
        exportData.chat_history = { messages = msgs, lastReply = lRep or "", lastUserPrompt = lUsr or "" }
      end
    end
  end
  exportData.enable_app_style_rules = (settings.enableAppStyleRules == true)
  exportData.rewrite_depth = normalizeRewriteDepth(settings.rewriteDepth)
  exportData.spoken_commands = (settings.spokenCommands == true)
  exportData.speech_timeout_ms = tostring(tonumber(settings.speechTimeoutMs) or 0)
  exportData.tts_speech_rate = tostring(tonumber(settings.ttsSpeechRate) or 1.0)
  exportData.tts_pitch = tostring(tonumber(settings.ttsPitch) or 1.0)
  if not isAutoPreUpdate and settings.includeApiKeysInBackup == false then
    exportData.customApiKey = ""
    exportData.customFallbackApiKey = ""
    exportData.custom_api_key = ""
    exportData.custom_fallback_api_key = ""
    exportData._api_keys_omitted = true
  end

  local payloadJson = cjson.encode(exportData)
  local fileName = isAutoPreUpdate and "Quick AI Dictation Pre-Update Backup.json" or "Quick AI Dictation Backup.json"
  local targetPath = dataDir .. fileName
  local f = io.open(targetPath, "w")
  if not f and pluginDir and pluginDir ~= "" then
    ensureDirExists(pluginDir)
    targetPath = pluginDir .. fileName
    f = io.open(targetPath, "w")
  end
  if f then
    f:write(payloadJson)
    f:close()
    return true, payloadJson
  end
  return false, nil
end

restorePreviewDlg = nil

function loadBackupFileDecoded()
  local f = io.open(dataDir .. "Quick AI Dictation Backup.json", "r")
  if not f and pluginDir and pluginDir ~= "" then
    f = io.open(pluginDir .. "Quick AI Dictation Backup.json", "r")
  end
  if not f then
    return nil, t("Backup file not found")
  end
  local raw = f:read("*all")
  f:close()
  local okDec, decoded = pcall(cjson.decode, raw)
  if not okDec or type(decoded) ~= "table" then
    return nil, t("Invalid backup file format")
  end
  return decoded, nil
end

function getBackupSummaryCounts(decoded)
  local function countDict(tObj)
    if type(tObj) ~= "table" then return 0 end
    local n = 0
    for _ in pairs(tObj) do n = n + 1 end
    return n
  end
  local function countJsonTable(strVal)
    local rawStr = trim(tostring(strVal or ""))
    if rawStr == "" then return 0 end
    local ok, parsed = pcall(cjson.decode, rawStr)
    if not ok or type(parsed) ~= "table" then return 0 end
    return (#parsed > 0) and #parsed or countDict(parsed)
  end
  return {
    styles = countJsonTable(decoded.customStylesJson or decoded.custom_styles_json),
    presets = countJsonTable(decoded.savedProfilesJson or decoded.saved_profiles_json),
    appRules = countJsonTable(decoded.appStyleRulesJson or decoded.app_style_rules_json),
    dictionary = countDict(decoded.word_dictionary),
    snippets = countJsonTable(decoded.voiceSnippetsJson or decoded.voice_snippets_json),
    dictationHistory = type(decoded.dictation_history) == "table" and #decoded.dictation_history or 0,
    chatMessages = (type(decoded.chat_history) == "table" and type(decoded.chat_history.messages) == "table") and #decoded.chat_history.messages or 0,
    hasStats = trim(tostring(decoded.dictationStatsJson or decoded.dictation_stats_json or "")) ~= "",
    hasApiKeys = decoded._api_keys_omitted ~= true and trim(tostring(decoded.customApiKey or decoded.custom_api_key or "")) ~= "",
  }
end

function restoreSettings(preDecoded, restoreSelection)
  local decoded = preDecoded
  if type(decoded) ~= "table" then
    local errMsg
    decoded, errMsg = loadBackupFileDecoded()
    if not decoded then
      return false, errMsg or t("Backup file not found")
    end
  end

  local sel = (type(restoreSelection) == "table" and restoreSelection) or {
    general = true,
    ai = true,
    presets = true,
    appRules = true,
    dictionary = true,
    snippets = true,
    stats = true,
    apiKeys = true,
    history = true,
  }

  local function pickBool(camel, snake, def)
    if decoded[camel] ~= nil then return decoded[camel] end
    if decoded[snake] ~= nil then return decoded[snake] end
    return def
  end

  if sel.general ~= false then
    settings.selectedLanguage = decoded.selectedLanguage or decoded.selected_language or "English (United States)"
    settings.selectedTargetLanguage = decoded.selectedTargetLanguage or decoded.selected_target_language or "English (United States)"
    settings.spokenCommands = (pickBool("spokenCommands", "spoken_commands", false) == true)
    settings.speechTimeoutMs = tonumber(decoded.speechTimeoutMs or decoded.speech_timeout_ms or 0) or 0
    settings.ttsSpeechRate = tonumber(decoded.ttsSpeechRate or decoded.tts_speech_rate or 1.0) or 1.0
    settings.ttsPitch = tonumber(decoded.ttsPitch or decoded.tts_pitch or 1.0) or 1.0
    settings.currentUILang = decoded.currentUILang or decoded.selected_ui_language or "English"
    settings.welcomeCompleted = (pickBool("welcomeCompleted", "welcome_completed", true) == true)
    local restoredOpenCfg = decoded.openingConfiguration or decoded.opening_configuration or "text_box_not_available"
    if restoredOpenCfg ~= "text_box_not_available" and restoredOpenCfg ~= "text_box_available_double_tap" and restoredOpenCfg ~= "focus_not_on_text_box" then
      restoredOpenCfg = "text_box_not_available"
    end
    settings.openingConfiguration = restoredOpenCfg
    settings.includeApiKeysInBackup = (pickBool("includeApiKeysInBackup", "include_api_keys_in_backup", true) ~= false)
    settings.includeHistoryInBackup = (pickBool("includeHistoryInBackup", "include_history_in_backup", false) == true)
    settings.autoCopyWhenTextBoxUnavailable = pickBool("autoCopyWhenTextBoxUnavailable", "auto_copy_when_textbox_unavailable", false)
    settings.copyToClipboard = pickBool("copyToClipboard", "copy_to_clipboard", false)
    settings.playSound = pickBool("playSound", "play_sound", true)
    settings.vibrateOnStartEnd = pickBool("vibrateOnStartEnd", "vibrate_on_start_end", true)
    settings.translateText = pickBool("translateText", "translate_text", false)
    settings.useContinuousVoiceDictation = pickBool("useContinuousVoiceDictation", "use_continuous_voice_dictation", false)
    settings.useCustomMode = pickBool("useCustomMode", "use_custom_mode", false)
    settings.voiceInsertMode = normalizeInsertMode(decoded.voiceInsertMode or decoded.voice_insert_mode or "insert_without_clearing", "insert_without_clearing")
    settings.enhanceInsertMode = normalizeInsertMode(decoded.enhanceInsertMode or decoded.enhance_insert_mode or "clear_and_insert", "clear_and_insert")
    settings.showPreview = (pickBool("showPreview", "show_preview", false) == true)
    settings.announceTTS = pickBool("announceTTS", "announce_tts", true)
    settings.playSettingsSound = pickBool("playSettingsSound", "play_settings_sound", true)
    settings.autoCheckUpdates = (pickBool("autoCheckUpdates", "auto_check_updates", true) ~= false)
    if decoded.new_line_option then
      save("new_line_option", decoded.new_line_option)
    end
    if decoded.custom_action_menu_json ~= nil then
      save("custom_action_menu_json", tostring(decoded.custom_action_menu_json))
    elseif decoded.customActionMenuJson ~= nil then
      save("custom_action_menu_json", tostring(decoded.customActionMenuJson))
    end
    if decoded.recent_languages then
      save("recent_languages", decoded.recent_languages)
      recentLanguages = {}
      for lang in decoded.recent_languages:gmatch("[^,]+") do
        table.insert(recentLanguages, lang)
      end
    end
  end

  if sel.ai ~= false then
    settings.selectedModel = normalizeDefaultAIModel(decoded.selectedModel or decoded.selected_model or DEFAULT_PROVIDER_NAME)
    settings.selectedMode = normalizeTextStyle(decoded.selectedMode or decoded.selected_mode or "normal")
    settings.customStylePrompt = decoded.customStylePrompt or decoded.custom_style_prompt or ""
    settings.recentTextStyles = decoded.recentTextStyles or decoded.recent_text_styles or ""
    settings.customStylesJson = decoded.customStylesJson or decoded.custom_styles_json or ""
    settings.customAiPersona = decoded.customAiPersona or decoded.custom_ai_persona or ""
    settings.privacyShield = (pickBool("privacyShield", "privacy_shield", false) == true)
    settings.shortReplyVerbatim = (pickBool("shortReplyVerbatim", "short_reply_verbatim", false) == true)
    settings.multilingualPreserve = (pickBool("multilingualPreserve", "multilingual_preserve", false) == true)
    settings.rewriteDepth = normalizeRewriteDepth(decoded.rewriteDepth or decoded.rewrite_depth or "balanced")
    settings.useAIMode = pickBool("useAIMode", "use_ai_mode", true)
    settings.addEmoji = pickBool("addEmoji", "add_emoji", true)
    settings.selectiveEmojiMode = pickBool("selectiveEmojiMode", "selective_emoji_mode", false)
    settings.provideContextForAI = pickBool("provideContextForAI", "provide_context_for_ai", false)
    settings.applyStyleInChat = (pickBool("applyStyleInChat", "apply_style_in_chat", false) == true)
    settings.smartEmojiGuard = (pickBool("smartEmojiGuard", "smart_emoji_guard", true) ~= false)
  end

  if sel.presets ~= false then
    settings.savedProfilesJson = decoded.savedProfilesJson or decoded.saved_profiles_json or ""
  end

  if sel.appRules ~= false then
    settings.appStyleRulesJson = decoded.appStyleRulesJson or decoded.app_style_rules_json or ""
    settings.enableAppStyleRules = (pickBool("enableAppStyleRules", "enable_app_style_rules", false) == true)
  end

  if sel.snippets ~= false then
    settings.voiceSnippetsJson = decoded.voiceSnippetsJson or decoded.voice_snippets_json or ""
  end

  if sel.stats ~= false then
    settings.dictationStatsJson = decoded.dictationStatsJson or decoded.dictation_stats_json or ""
  end

  if sel.apiKeys ~= false then
    settings.customBaseUrl = decoded.customBaseUrl or decoded.custom_base_url or ""
    if decoded._api_keys_omitted ~= true then
      settings.customApiKey = decoded.customApiKey or decoded.custom_api_key or decoded.customGeminiAPI or decoded.custom_gemini_api or ""
      settings.customFallbackApiKey = decoded.customFallbackApiKey or decoded.custom_fallback_api_key or ""
    end
    settings.customModel = decoded.customModel or decoded.custom_model or "gpt-4o-mini"
    settings.customFallbackBaseUrl = decoded.customFallbackBaseUrl or decoded.custom_fallback_base_url or ""
    settings.customFallbackModel = decoded.customFallbackModel or decoded.custom_fallback_model or "gpt-4o-mini"
    settings.fallbackToDefaultAI = (pickBool("fallbackToDefaultAI", "fallback_to_default_ai", true) ~= false)
    settings.useCustomAPI = pickBool("useCustomAPI", "use_custom_api", false)
  end

  if sel.history ~= false then
    if type(decoded.dictation_history) == "table" and type(saveDictationHistoryList) == "function" then
      pcall(saveDictationHistoryList, decoded.dictation_history)
    end
    if type(decoded.chat_history) == "table" and type(decoded.chat_history.messages) == "table" and type(saveChatHistoryToDisk) == "function" then
      pcall(saveChatHistoryToDisk, decoded.chat_history.messages, decoded.chat_history.lastReply or "", decoded.chat_history.lastUserPrompt or "")
      if chatHistory ~= nil then chatHistory = decoded.chat_history.messages end
      if lastChatReply ~= nil then lastChatReply = decoded.chat_history.lastReply or "" end
      if lastChatUserPrompt ~= nil then lastChatUserPrompt = decoded.chat_history.lastUserPrompt or "" end
    end
  end

  if sel.dictionary ~= false and decoded.word_dictionary then
    wordDict = decoded.word_dictionary
    saveWordDictionary()
  end

  save("selected_language", settings.selectedLanguage)
  save("selected_target_language", settings.selectedTargetLanguage)
  save("selected_model", settings.selectedModel)
  save("copy_to_clipboard", settings.copyToClipboard)
  save("use_ai_mode", settings.useAIMode)
  save("add_emoji", settings.addEmoji)
  save("selective_emoji_mode", settings.selectiveEmojiMode)
  save("play_sound", settings.playSound)
  save("vibrate_on_start_end", settings.vibrateOnStartEnd)
  save("translate_text", settings.translateText)
  save("selected_mode", settings.selectedMode)
  save("custom_style_prompt", settings.customStylePrompt)
  save("custom_styles_json", settings.customStylesJson)
  save("saved_profiles_json", settings.savedProfilesJson)
  save("app_style_rules_json", settings.appStyleRulesJson)
  save("custom_ai_persona", settings.customAiPersona)
  save("voice_snippets_json", settings.voiceSnippetsJson)
  save("dictation_stats_json", settings.dictationStatsJson)
  save("include_history_in_backup", settings.includeHistoryInBackup)
  save("privacy_shield", settings.privacyShield)
  save("short_reply_verbatim", settings.shortReplyVerbatim)
  save("multilingual_preserve", settings.multilingualPreserve)
  save("welcome_completed", settings.welcomeCompleted)
  save("enable_app_style_rules", settings.enableAppStyleRules)
  save("rewrite_depth", settings.rewriteDepth)
  save("spoken_commands", settings.spokenCommands)
  save("recent_text_styles", settings.recentTextStyles)
  save("apply_style_in_chat", settings.applyStyleInChat)
  save("smart_emoji_guard", settings.smartEmojiGuard)
  save("speech_timeout_ms", tostring(settings.speechTimeoutMs))
  save("tts_speech_rate", tostring(settings.ttsSpeechRate))
  save("tts_pitch", tostring(settings.ttsPitch))
  save("use_continuous_voice_dictation", settings.useContinuousVoiceDictation)
  save("use_custom_mode", settings.useCustomMode)
  save("voice_insert_mode", settings.voiceInsertMode)
  save("enhance_insert_mode", settings.enhanceInsertMode)
  save("show_preview", settings.showPreview)
  save("provide_context_for_ai", settings.provideContextForAI)
  save("announce_tts", settings.announceTTS)
  save("use_custom_api", settings.useCustomAPI)
  save("custom_base_url", settings.customBaseUrl)
  save("custom_api_key", settings.customApiKey)
  save("custom_model", settings.customModel)
  save("custom_fallback_base_url", settings.customFallbackBaseUrl)
  save("custom_fallback_api_key", settings.customFallbackApiKey)
  save("custom_fallback_model", settings.customFallbackModel)
  save("fallback_to_default_ai", settings.fallbackToDefaultAI)
  save("auto_check_updates", settings.autoCheckUpdates)
  save("selected_ui_language", settings.currentUILang)
  save("opening_configuration", settings.openingConfiguration)
  save("include_api_keys_in_backup", settings.includeApiKeysInBackup)
  save("play_settings_sound", settings.playSettingsSound)
  save("auto_copy_when_textbox_unavailable", settings.autoCopyWhenTextBoxUnavailable)
  reloadAllSettingsFromPreferences()
  loadTranslationStrings()
  reloadTranslationStrings = loadTranslationStrings
  return true, t("Settings restored successfully")
end

function showRestorePreviewDialog()
  local decoded, errMsg = loadBackupFileDecoded()
  if not decoded then
    service.speak(errMsg or t("Backup file not found"))
    return
  end
  if restorePreviewDlg then
    pcall(function() restorePreviewDlg.dismiss() end)
    restorePreviewDlg = nil
  end
  local counts = getBackupSummaryCounts(decoded)
  local summaryLines = {
    t("Word Dictionary") .. ": " .. tostring(counts.dictionary),
    t("Voice Snippets") .. ": " .. tostring(counts.snippets),
    t("Custom Styles") .. ": " .. tostring(counts.styles),
    t("Quick Presets") .. ": " .. tostring(counts.presets),
    t("App Auto Style Rules") .. ": " .. tostring(counts.appRules),
    t("Dictation History & Undo") .. ": " .. tostring(counts.dictationHistory) .. " | " .. t("Chat with AI") .. ": " .. tostring(counts.chatMessages),
  }
  local function makeCheck(idName, labelStr, isChecked, isEnabled)
    return {
      CheckBox,
      id = idName,
      text = labelStr,
      contentDescription = labelStr,
      checked = isChecked,
      enabled = (isEnabled ~= false),
      textColor = "#F8FAFC",
      backgroundColor = "#1E293B",
      padding = "10dp",
      textSize = 13,
      layout_width = "fill",
      layout_height = "wrap_content",
    }
  end
  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "16dp",
      {
        TextView,
        text = t("Choose which items to restore from Quick AI Dictation Backup.json:"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 13,
        paddingBottom = "8dp",
      },
      {
        TextView,
        id = "restore_summary_text",
        text = table.concat(summaryLines, "\n"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        backgroundColor = "#1E293B",
        padding = "10dp",
        textSize = 12,
      },
      makeCheck("rst_chk_general", t("General Settings") .. " & " .. t("Language Settings"), true, true),
      makeCheck("rst_chk_ai", t("AI & Model Settings") .. " (" .. tostring(counts.styles) .. ")", true, true),
      makeCheck("rst_chk_presets", t("Quick Presets") .. " (" .. tostring(counts.presets) .. ")", counts.presets > 0, true),
      makeCheck("rst_chk_rules", t("App Auto Style Rules") .. " (" .. tostring(counts.appRules) .. ")", counts.appRules > 0, true),
      makeCheck("rst_chk_dict", t("Word Dictionary") .. " (" .. tostring(counts.dictionary) .. ")", counts.dictionary > 0, true),
      makeCheck("rst_chk_snippets", t("Voice Snippets") .. " (" .. tostring(counts.snippets) .. ")", counts.snippets > 0, true),
      makeCheck("rst_chk_stats", t("Dictation Statistics"), counts.hasStats, counts.hasStats),
      makeCheck("rst_chk_keys", t("Custom API Configuration"), counts.hasApiKeys, true),
      makeCheck("rst_chk_history", t("Dictation & Chat History") .. " (" .. tostring(counts.dictationHistory + counts.chatMessages) .. ")", (counts.dictationHistory + counts.chatMessages) > 0, (counts.dictationHistory + counts.chatMessages) > 0),
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "12dp",
        btn(t("Restore Selected"), "#16A34A", function()
          vibrate()
          local function checkedOf(cb)
            local ok, res = pcall(function() return cb and cb.isChecked() == true end)
            return ok and res == true
          end
          local sel = {
            general = checkedOf(rst_chk_general),
            ai = checkedOf(rst_chk_ai),
            presets = checkedOf(rst_chk_presets),
            appRules = checkedOf(rst_chk_rules),
            dictionary = checkedOf(rst_chk_dict),
            snippets = checkedOf(rst_chk_snippets),
            stats = checkedOf(rst_chk_stats),
            apiKeys = checkedOf(rst_chk_keys),
            history = checkedOf(rst_chk_history),
          }
          local ok, msg = restoreSettings(decoded, sel)
          if ok then
            service.speak(t("Settings restored successfully"))
            if restorePreviewDlg then pcall(function() restorePreviewDlg.dismiss() end); restorePreviewDlg = nil end
            if backupDlg then pcall(function() backupDlg.dismiss() end) end
            if subSettingsDlg then pcall(function() subSettingsDlg.dismiss() end) end
            if settingsMainDlg then pcall(function() settingsMainDlg.dismiss() end) end
          else
            service.speak(msg or t("Backup file not found"))
          end
        end, 1),
        btn(t("Back"), "#475569", function()
          vibrate()
          if restorePreviewDlg then pcall(function() restorePreviewDlg.dismiss() end); restorePreviewDlg = nil end
        end, 1),
      },
    },
  }
  restorePreviewDlg = dlgCreate(t("Restore Preview"), layout)
end

function reloadAllSettingsFromPreferences()
  settings.selectedLanguage = prefs.getString("selected_language", "English (United States)")
  settings.selectedTargetLanguage = prefs.getString("selected_target_language", "English (United States)")
  settings.selectedModel = normalizeDefaultAIModel(prefs.getString("selected_model", DEFAULT_PROVIDER_NAME))
  settings.copyToClipboard = prefs.getBoolean("copy_to_clipboard", false)
  settings.useAIMode = prefs.getBoolean("use_ai_mode", true)
  settings.addEmoji = prefs.getBoolean("add_emoji", true)
  settings.selectiveEmojiMode = prefs.getBoolean("selective_emoji_mode", false)
  settings.playSound = prefs.getBoolean("play_sound", true)
  settings.vibrateOnStartEnd = prefs.getBoolean("vibrate_on_start_end", true)
  settings.translateText = prefs.getBoolean("translate_text", false)
  settings.selectedMode = normalizeTextStyle(prefs.getString("selected_mode", "normal"))
  settings.customStylePrompt = prefs.getString("custom_style_prompt", "")
  settings.customStylesJson = prefs.getString("custom_styles_json", "")
  settings.savedProfilesJson = prefs.getString("saved_profiles_json", "")
  settings.appStyleRulesJson = prefs.getString("app_style_rules_json", "")
  settings.enableAppStyleRules = prefs.getBoolean("enable_app_style_rules", false)
  settings.rewriteDepth = normalizeRewriteDepth(prefs.getString("rewrite_depth", "balanced"))
  settings.spokenCommands = prefs.getBoolean("spoken_commands", false)
  settings.recentTextStyles = prefs.getString("recent_text_styles", "")
  settings.applyStyleInChat = prefs.getBoolean("apply_style_in_chat", false)
  settings.smartEmojiGuard = prefs.getBoolean("smart_emoji_guard", true)
  settings.speechTimeoutMs = tonumber(prefs.getString("speech_timeout_ms", "0")) or 0
  settings.ttsSpeechRate = tonumber(prefs.getString("tts_speech_rate", "1.0")) or 1.0
  settings.ttsPitch = tonumber(prefs.getString("tts_pitch", "1.0")) or 1.0
  settings.includeApiKeysInBackup = prefs.getBoolean("include_api_keys_in_backup", true)
  settings.useContinuousVoiceDictation = prefs.getBoolean("use_continuous_voice_dictation", false)
  settings.useCustomMode = prefs.getBoolean("use_custom_mode", false)
  settings.voiceInsertMode = normalizeInsertMode(prefs.getString("voice_insert_mode", "insert_without_clearing"), "insert_without_clearing")
  settings.enhanceInsertMode = normalizeInsertMode(prefs.getString("enhance_insert_mode", "clear_and_insert"), "clear_and_insert")
  settings.showPreview = prefs.getBoolean("show_preview", false)
  settings.provideContextForAI = prefs.getBoolean("provide_context_for_ai", false)
  settings.announceTTS = prefs.getBoolean("announce_tts", true)
  settings.useCustomAPI = prefs.getBoolean("use_custom_api", false)
  settings.customBaseUrl = prefs.getString("custom_base_url", "")
  settings.customApiKey = prefs.getString("custom_api_key", prefs.getString("custom_gemini_api", ""))
  settings.customModel = prefs.getString("custom_model", "gpt-4o-mini")
  settings.customFallbackBaseUrl = prefs.getString("custom_fallback_base_url", "")
  settings.customFallbackApiKey = prefs.getString("custom_fallback_api_key", "")
  settings.customFallbackModel = prefs.getString("custom_fallback_model", "gpt-4o-mini")
  settings.fallbackToDefaultAI = prefs.getBoolean("fallback_to_default_ai", true)
  settings.currentUILang = prefs.getString("selected_ui_language", "English")
  settings.openingConfiguration = prefs.getString("opening_configuration", "text_box_not_available")
  settings.playSettingsSound = prefs.getBoolean("play_settings_sound", true)
  settings.autoCopyWhenTextBoxUnavailable = prefs.getBoolean("auto_copy_when_textbox_unavailable", false)
  settings.customActionMenuJson = prefs.getString("custom_action_menu_json", "")
  settings.autoCheckUpdates = prefs.getBoolean("auto_check_updates", true)
  settings.customAiPersona = prefs.getString("custom_ai_persona", "")
  settings.voiceSnippetsJson = prefs.getString("voice_snippets_json", "")
  settings.dictationStatsJson = prefs.getString("dictation_stats_json", "")
  settings.includeHistoryInBackup = prefs.getBoolean("include_history_in_backup", false)
  settings.privacyShield = prefs.getBoolean("privacy_shield", false)
  settings.shortReplyVerbatim = prefs.getBoolean("short_reply_verbatim", false)
  settings.multilingualPreserve = prefs.getBoolean("multilingual_preserve", false)
  settings.welcomeCompleted = prefs.getBoolean("welcome_completed", false)
end

function clearAllSettings()
  local keepVerCode = getPrefString("installed_version_code", "")
  local keepVerName = getPrefString("installed_version_name", "")
  prefsEditor.clear()
  prefsEditor.apply()
  if keepVerCode ~= "" then save("installed_version_code", keepVerCode) end
  if keepVerName ~= "" then save("installed_version_name", keepVerName) end
  save("custom_action_menu_json", "")
  wordDict = {}
  recentLanguages = {}
  local f = io.open(dataDir .. "word_dictionary.txt", "w")
  if f then
    f:close()
  end
  if type(saveDictationHistoryList) == "function" then
    pcall(saveDictationHistoryList, {})
  end
  if type(saveChatHistoryToDisk) == "function" then
    pcall(saveChatHistoryToDisk, {}, "", "")
  end
  if chatHistory ~= nil then chatHistory = {} end
  if lastChatReply ~= nil then lastChatReply = "" end
  if lastChatUserPrompt ~= nil then lastChatUserPrompt = "" end
  settings = {
    selectedLanguage = "English (United States)",
    selectedTargetLanguage = "English (United States)",
    selectedModel = DEFAULT_PROVIDER_NAME,
    copyToClipboard = false,
    useAIMode = true,
    addEmoji = true,
    selectiveEmojiMode = false,
    playSound = true,
    vibrateOnStartEnd = true,
    translateText = false,
    selectedMode = "normal",
    customStylePrompt = "",
    customStylesJson = "",
    savedProfilesJson = "",
    appStyleRulesJson = "",
    enableAppStyleRules = false,
    rewriteDepth = "balanced",
    spokenCommands = false,
    recentTextStyles = "",
    applyStyleInChat = false,
    smartEmojiGuard = true,
    speechTimeoutMs = 0,
    useContinuousVoiceDictation = false,
    useCustomMode = false,
    voiceInsertMode = "insert_without_clearing",
    enhanceInsertMode = "clear_and_insert",
    showPreview = false,
    provideContextForAI = false,
    announceTTS = true,
    ttsSpeechRate = 1.0,
    ttsPitch = 1.0,
    includeApiKeysInBackup = true,
    useCustomAPI = false,
    customBaseUrl = "",
    customApiKey = "",
    customModel = "gpt-4o-mini",
    customFallbackBaseUrl = "",
    customFallbackApiKey = "",
    customFallbackModel = "gpt-4o-mini",
    fallbackToDefaultAI = true,
    currentUILang = "English",
    openingConfiguration = "text_box_not_available",
    playSettingsSound = true,
    autoCopyWhenTextBoxUnavailable = false,
    customActionMenuJson = "",
    autoCheckUpdates = true,
    customAiPersona = "",
    voiceSnippetsJson = "",
    dictationStatsJson = "",
    includeHistoryInBackup = false,
    privacyShield = false,
    shortReplyVerbatim = false,
    multilingualPreserve = false,
    welcomeCompleted = false,
  }
  loadTranslationStrings()
reloadTranslationStrings = loadTranslationStrings
  updateTTS()
end

function showBackupRestoreDialog()
  backupDlg = dlgCreate(t("Backup and Restore"), {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "20dp",
    backgroundColor = "#1A237E",
    {
      TextView,
      text = t("Create a backup of all your settings and preferences, or restore from a previous backup."),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#FFFFFF",
      textSize = 14,
      padding = "10dp",
    },
    makeSwitchItem("include_api_keys_backup_switch", "Include Custom API Keys in Backup", settings.includeApiKeysInBackup ~= false),
    makeSwitchItem("include_history_backup_switch", "Include Dictation & Chat History in Backup", settings.includeHistoryInBackup == true),
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_marginTop = "20dp",
      btn(t("Backup"), "#4CAF50", function()
        vibrate()
        service.speak(t("Creating backup..."))
        local ok = backupSettings()
        if ok then
          service.speak(t("Backup created successfully"))
        else
          service.speak(t("Failed to create backup"))
        end
      end, 1),
      btn(t("Restore"), "#2196F3", function()
        vibrate()
        service.speak(t("Checking for backup..."))
        showRestorePreviewDialog()
      end, 1),
    },
    btn(t("Share Backup"), "#0284C7", function()
      vibrate()
      local ok, payloadJson = backupSettings()
      if ok and payloadJson and payloadJson ~= "" then
        pcall(function()
          local intent = Intent(Intent.ACTION_SEND)
          intent.setType("text/plain")
          intent.putExtra(Intent.EXTRA_SUBJECT, "Quick AI Dictation Backup")
          intent.putExtra(Intent.EXTRA_TEXT, payloadJson)
          local chooser = Intent.createChooser(intent, t("Share Backup"))
          chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
          context.startActivity(chooser)
        end)
      else
        service.speak(t("Failed to create backup"))
      end
    end),
    btn(t("Back"), "#475569", function()
      vibrate()
      backupDlg.dismiss()
    end),
  })
  bindSettingSwitch(include_api_keys_backup_switch, "includeApiKeysInBackup", "include_api_keys_in_backup", "API keys will be included in backup", "API keys will be excluded from backup")
  bindSettingSwitch(include_history_backup_switch, "includeHistoryInBackup", "include_history_in_backup", "Dictation and chat history will be included in backup", "Dictation and chat history excluded from backup")
end

function showAddWordDialog(editSrc, editRepl)
  local isEdit = (editSrc ~= nil and editSrc ~= "")
  addWordDlg = dlgCreate(isEdit and t("Edit Word") or t("Add a New Word"), {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "20dp",
    backgroundColor = "#2E7D32",
    {
      TextView,
      text = t("Original Word"),
      layout_width = "wrap_content",
      layout_height = "wrap_content",
      textColor = "#FFFFFF",
      textSize = 14,
      padding = "5dp",
    },
    {
      EditText,
      id = "original_word_input",
      text = editSrc or "",
      layout_width = "fill",
      layout_height = "wrap_content",
      hint = t("Enter original word"),
      backgroundColor = "#FFFFFF",
      textColor = "#000000",
      padding = "10dp",
      textSize = 14,
    },
    {
      TextView,
      text = t("Replace With"),
      layout_width = "wrap_content",
      layout_height = "wrap_content",
      textColor = "#FFFFFF",
      textSize = 14,
      padding = "5dp",
    },
    {
      EditText,
      id = "replacement_word_input",
      text = editRepl or "",
      layout_width = "fill",
      layout_height = "wrap_content",
      hint = t("Enter replacement word"),
      backgroundColor = "#FFFFFF",
      textColor = "#000000",
      padding = "10dp",
      textSize = 14,
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_marginTop = "15dp",
      btn(t("Save"), "#4CAF50", function()
        vibrate()
        local orig = trim(tostring(original_word_input.getText()))
        local repl = trim(tostring(replacement_word_input.getText()))
        if orig ~= "" and repl ~= "" then
          if isEdit and editSrc ~= orig then
            wordDict[editSrc] = nil
          end
          wordDict[orig] = repl
          saveWordDictionary()
          service.speak(t("Word saved successfully"))
          addWordDlg.dismiss()
          if wordDictDlg then
            wordDictDlg.dismiss()
          end
          showWordDictionaryDialog()
        else
          service.speak(t("Please enter both original and replacement words"))
        end
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        addWordDlg.dismiss()
      end, 1),
    },
  })
end

function showWordDictionaryDialog()
  loadWordDictionary()
  local entries = {}
  local keyList = {}
  for src, _ in pairs(wordDict) do
    table.insert(keyList, src)
  end
  table.sort(keyList, function(a, b) return a:lower() < b:lower() end)
  for _, src in ipairs(keyList) do
    table.insert(entries, src .. " → " .. tostring(wordDict[src]))
  end
  wordDictDlg = dlgCreate(t("Word Dictionary"), {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#1A237E",
    btn(t("Add a New Word"), "#3F51B5", function()
      vibrate()
      showAddWordDialog()
    end),
    {
      TextView,
      text = t("Saved Words") .. " (" .. #entries .. ")",
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#FFFFFF",
      textSize = 16,
      padding = "8dp",
      gravity = "center",
    },
    {
      EditText,
      id = "word_search_box",
      hint = t("Search dictionary..."),
      layout_width = "fill",
      layout_height = "wrap_content",
      backgroundColor = "#1E293B",
      textColor = "#FFFFFF",
      hintTextColor = "#94A3B8",
      padding = "10dp",
      textSize = 13,
      singleLine = true,
      layout_margin = "8dp",
    },
    {
      ListView,
      id = "word_list_view",
      layout_width = "fill",
      layout_height = "0dp",
      layout_weight = 1,
      backgroundColor = "#FFFFFF",
      layout_margin = "10dp",
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_margin = "10dp",
      btn(t("Export"), "#0D9488", function()
        vibrate()
        if #keyList == 0 then
          service.speak(t("No saved words to export"))
          return
        end
        ensureDirExists(dataDir)
        local expPath = tostring(dataDir or "") .. "word_dictionary_export.txt"
        local lines = {}
        for _, srcKey in ipairs(keyList) do
          table.insert(lines, srcKey .. "|" .. tostring(wordDict[srcKey]))
        end
        local f = io.open(expPath, "w")
        if f then
          f:write(table.concat(lines, "\n") .. "\n")
          f:close()
          pcall(function() service.copy(expPath) end)
          service.speak(t("Dictionary exported to Downloads folder"))
        else
          service.speak(t("Failed to export file"))
        end
      end, 1),
      btn(t("Import"), "#0284C7", function()
        vibrate()
        local impPath = tostring(dataDir or "") .. "word_dictionary_export.txt"
        local f = io.open(impPath, "r")
        if not f and pluginDir and pluginDir ~= "" then
          f = io.open(tostring(pluginDir) .. "word_dictionary_export.txt", "r")
        end
        if not f then
          service.speak(t("Dictionary import file not found"))
          return
        end
        local importedCount = 0
        for line in f:lines() do
          local cleaned = trim(line)
          if cleaned ~= "" then
            local s, r = cleaned:match("^(.-)%s*|%s*(.+)$")
            if not s then s, r = cleaned:match("^(.-)%s*%-%>%s*(.+)$") end
            if not s then s, r = cleaned:match("^(.-)%s*→%s*(.+)$") end
            if not s then s, r = cleaned:match("^(.-)%s*=%s*(.+)$") end
            s = trim(s or "")
            r = trim(r or "")
            if s ~= "" and r ~= "" then
              wordDict[s] = r
              importedCount = importedCount + 1
            end
          end
        end
        f:close()
        if importedCount > 0 then
          saveWordDictionary()
          service.speak(t("Word dictionary imported") .. " (" .. tostring(importedCount) .. ")")
          if wordDictDlg then pcall(function() wordDictDlg.dismiss() end) end
          showWordDictionaryDialog()
        else
          service.speak(t("No valid words found in import file"))
        end
      end, 1),
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_margin = "10dp",
      btn(t("Clear All Words"), "#FF5722", function()
        vibrate()
        clearWordsConfirmDlg = dlgCreate(t("Confirm Clear"), {
          LinearLayout,
          orientation = LinearLayout.VERTICAL,
          layout_width = "fill",
          layout_height = "wrap_content",
          padding = "20dp",
          backgroundColor = "#B71C1C",
          {
            TextView,
            text = t("Are you sure you want to clear all saved words?"),
            layout_width = "fill",
            layout_height = "wrap_content",
            textColor = "#FFFFFF",
            textSize = 14,
            padding = "10dp",
            gravity = "center",
          },
          {
            LinearLayout,
            orientation = LinearLayout.HORIZONTAL,
            layout_width = "fill",
            layout_height = "wrap_content",
            layout_marginTop = "15dp",
            btn(t("Yes"), "#F44336", function()
              vibrate()
              wordDict = {}
              saveWordDictionary()
              service.speak(t("All words cleared"))
              clearWordsConfirmDlg.dismiss()
              wordDictDlg.dismiss()
              showWordDictionaryDialog()
            end, 1),
            btn(t("No"), "#4CAF50", function()
              vibrate()
              clearWordsConfirmDlg.dismiss()
            end, 1),
          },
        })
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        wordDictDlg.dismiss()
      end, 1),
    },
  })
  local visibleEntries = entries
  local visibleKeys = keyList
  if #entries > 0 then
    word_list_view.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, entries))
    pcall(function()
      if word_search_box then
        word_search_box.addTextChangedListener({
          onTextChanged = function(seqText)
            local q = trim(tostring(seqText or "")):lower()
            local filtered = {}
            local filteredKeys = {}
            for idx, row in ipairs(entries) do
              if q == "" or row:lower():find(q, 1, true) then
                table.insert(filtered, row)
                table.insert(filteredKeys, keyList[idx])
              end
            end
            visibleEntries = filtered
            visibleKeys = filteredKeys
            word_list_view.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, filtered))
          end,
        })
      end
    end)
    word_list_view.setOnItemClickListener({
      onItemClick = function(_, _, position, _)
        local rowStr = visibleEntries[position + 1]
        if not rowStr then return end
        local keyWord = visibleKeys[position + 1] or rowStr:match("^(.-) →")
        if keyWord then
          if wordActionDlg then pcall(function() wordActionDlg.dismiss() end); wordActionDlg = nil end
          wordActionDlg = dlgCreate(keyWord, {
            LinearLayout,
            orientation = LinearLayout.VERTICAL,
            layout_width = "fill",
            layout_height = "wrap_content",
            padding = "16dp",
            backgroundColor = "#0F172A",
            {
              TextView,
              text = rowStr,
              layout_width = "fill",
              layout_height = "wrap_content",
              textColor = "#F8FAFC",
              backgroundColor = "#1E293B",
              padding = "12dp",
              textSize = 14,
            },
            btn(t("Edit Word"), "#0284C7", function()
              vibrate()
              wordActionDlg.dismiss()
              showAddWordDialog(keyWord, wordDict[keyWord] or "")
            end),
            btn(t("Delete Word"), "#DC2626", function()
              vibrate()
              wordActionDlg.dismiss()
              deleteWordConfirmDlg = dlgCreate(t("Delete Word"), {
                LinearLayout,
                orientation = LinearLayout.VERTICAL,
                layout_width = "fill",
                layout_height = "wrap_content",
                padding = "20dp",
                backgroundColor = "#D32F2F",
                {
                  TextView,
                  text = t("Do you want to delete this word?") .. "\n" .. rowStr,
                  layout_width = "fill",
                  layout_height = "wrap_content",
                  textColor = "#FFFFFF",
                  textSize = 14,
                  padding = "10dp",
                  gravity = "center",
                },
                {
                  LinearLayout,
                  orientation = LinearLayout.HORIZONTAL,
                  layout_width = "fill",
                  layout_height = "wrap_content",
                  layout_marginTop = "15dp",
                  btn(t("Delete"), "#F44336", function()
                    vibrate()
                    wordDict[keyWord] = nil
                    saveWordDictionary()
                    service.speak(t("Word deleted successfully"))
                    deleteWordConfirmDlg.dismiss()
                    wordDictDlg.dismiss()
                    showWordDictionaryDialog()
                  end, 1),
                  btn(t("Cancel"), "#4CAF50", function()
                    vibrate()
                    deleteWordConfirmDlg.dismiss()
                  end, 1),
                },
              })
            end),
            btn(t("Back"), "#475569", function()
              vibrate()
              wordActionDlg.dismiss()
            end),
          })
        end
      end,
    })
  else
    word_list_view.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, { t("No words saved yet") }))
  end
end

function showAddSnippetDialog(editTrig, editExp)
  local isEdit = (editTrig ~= nil and editTrig ~= "")
  if snippetAddDlg then
    pcall(function() snippetAddDlg.dismiss() end)
    snippetAddDlg = nil
  end
  snippetAddDlg = dlgCreate(isEdit and t("Edit Snippet") or t("Add New Snippet"), {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "18dp",
    backgroundColor = "#0F172A",
    {
      TextView,
      text = t("Trigger Phrase"),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#38BDF8",
      textSize = 13,
      padding = "6dp",
    },
    {
      EditText,
      id = "snippet_trigger_input",
      text = editTrig or "",
      hint = t("e.g., my email or office address"),
      layout_width = "fill",
      layout_height = "wrap_content",
      backgroundColor = "#1E293B",
      textColor = "#FFFFFF",
      hintTextColor = "#94A3B8",
      padding = "10dp",
      textSize = 14,
      singleLine = true,
    },
    {
      TextView,
      text = t("Expansion Text"),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#38BDF8",
      textSize = 13,
      padding = "6dp",
    },
    {
      EditText,
      id = "snippet_expansion_input",
      text = editExp or "",
      hint = t("Full text to insert when trigger is spoken"),
      layout_width = "fill",
      layout_height = "wrap_content",
      minLines = 2,
      maxLines = 6,
      singleLine = false,
      gravity = "top|left",
      backgroundColor = "#1E293B",
      textColor = "#FFFFFF",
      hintTextColor = "#94A3B8",
      padding = "10dp",
      textSize = 14,
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_marginTop = "14dp",
      btn(t("Save"), "#16A34A", function()
        vibrate()
        local trig = trim(tostring(snippet_trigger_input.getText()))
        local exp = trim(tostring(snippet_expansion_input.getText()))
        if trig == "" or exp == "" then
          service.speak(t("Please fill both fields"))
          return
        end
        local snippets = loadVoiceSnippets()
        if isEdit and editTrig ~= trig then
          snippets[editTrig] = nil
        end
        snippets[trig] = exp
        saveVoiceSnippets(snippets)
        service.speak(t("Snippet saved successfully"))
        if snippetAddDlg then pcall(function() snippetAddDlg.dismiss() end); snippetAddDlg = nil end
        if snippetsDlg then pcall(function() snippetsDlg.dismiss() end); snippetsDlg = nil end
        showVoiceSnippetsDialog()
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        if snippetAddDlg then pcall(function() snippetAddDlg.dismiss() end); snippetAddDlg = nil end
      end, 1),
    },
  })
end

function showVoiceSnippetsDialog()
  if snippetsDlg then
    pcall(function() snippetsDlg.dismiss() end)
    snippetsDlg = nil
  end
  local snippets = loadVoiceSnippets()
  local entries = {}
  local keyList = {}
  for trig, _ in pairs(snippets) do
    table.insert(keyList, trig)
  end
  table.sort(keyList, function(a, b) return a:lower() < b:lower() end)
  for _, trig in ipairs(keyList) do
    table.insert(entries, trig .. " → " .. tostring(snippets[trig]))
  end

  snippetsDlg = dlgCreate(t("Voice Snippets"), {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "12dp",
    backgroundColor = "#0F172A",
    {
      TextView,
      text = t("Speak any trigger phrase to auto-expand it offline without waiting for AI."),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#CBD5E1",
      textSize = 13,
      padding = "8dp",
    },
    btn(t("Add New Snippet"), "#16A34A", function()
      vibrate()
      showAddSnippetDialog()
    end),
    {
      EditText,
      id = "snippet_search_box",
      hint = t("Search snippets..."),
      layout_width = "fill",
      layout_height = "wrap_content",
      backgroundColor = "#1E293B",
      textColor = "#FFFFFF",
      hintTextColor = "#94A3B8",
      padding = "10dp",
      textSize = 13,
      singleLine = true,
      layout_margin = "6dp",
    },
    {
      ListView,
      id = "snippet_list_view",
      layout_width = "fill",
      layout_height = "0dp",
      layout_weight = 1,
      backgroundColor = "#FFFFFF",
      layout_margin = "8dp",
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_margin = "6dp",
      btn(t("Export"), "#0D9488", function()
        vibrate()
        if #keyList == 0 then
          service.speak(t("No snippets saved yet"))
          return
        end
        ensureDirExists(dataDir)
        local expPath = tostring(dataDir or "") .. "voice_snippets_export.txt"
        local lines = {}
        for _, trig in ipairs(keyList) do
          table.insert(lines, trig .. "|" .. tostring(snippets[trig]):gsub("\n", "\\n"))
        end
        local f = io.open(expPath, "w")
        if f then
          f:write(table.concat(lines, "\n") .. "\n")
          f:close()
          pcall(function() service.copy(expPath) end)
          service.speak(t("Snippets exported to Downloads folder"))
        else
          service.speak(t("Failed to export file"))
        end
      end, 1),
      btn(t("Import"), "#0284C7", function()
        vibrate()
        local impPath = tostring(dataDir or "") .. "voice_snippets_export.txt"
        local f = io.open(impPath, "r")
        if not f and pluginDir and pluginDir ~= "" then
          f = io.open(tostring(pluginDir) .. "voice_snippets_export.txt", "r")
        end
        if not f then
          service.speak(t("Snippets import file not found"))
          return
        end
        local importedCount = 0
        for line in f:lines() do
          local cleaned = trim(line)
          if cleaned ~= "" then
            local s, r = cleaned:match("^(.-)%s*|%s*(.+)$")
            if not s then s, r = cleaned:match("^(.-)%s*%-%>%s*(.+)$") end
            if not s then s, r = cleaned:match("^(.-)%s*→%s*(.+)$") end
            s = trim(s or "")
            r = trim((r or ""):gsub("\\n", "\n"))
            if s ~= "" and r ~= "" then
              snippets[s] = r
              importedCount = importedCount + 1
            end
          end
        end
        f:close()
        if importedCount > 0 then
          saveVoiceSnippets(snippets)
          service.speak(t("Voice snippets imported") .. " (" .. tostring(importedCount) .. ")")
          if snippetsDlg then pcall(function() snippetsDlg.dismiss() end); snippetsDlg = nil end
          showVoiceSnippetsDialog()
        else
          service.speak(t("No valid snippets found in import file"))
        end
      end, 1),
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_margin = "6dp",
      btn(t("Clear All"), "#DC2626", function()
        vibrate()
        if #keyList == 0 then
          service.speak(t("No snippets saved yet"))
          return
        end
        snippetClearDlg = dlgCreate(t("Confirm Clear"), {
          LinearLayout,
          orientation = LinearLayout.VERTICAL,
          layout_width = "fill",
          layout_height = "wrap_content",
          padding = "18dp",
          backgroundColor = "#B71C1C",
          {
            TextView,
            text = t("Are you sure you want to clear all saved snippets?"),
            layout_width = "fill",
            layout_height = "wrap_content",
            textColor = "#FFFFFF",
            textSize = 14,
            padding = "10dp",
            gravity = "center",
          },
          {
            LinearLayout,
            orientation = LinearLayout.HORIZONTAL,
            layout_width = "fill",
            layout_height = "wrap_content",
            layout_marginTop = "12dp",
            btn(t("Yes"), "#F44336", function()
              vibrate()
              saveVoiceSnippets({})
              service.speak(t("All snippets cleared"))
              if snippetClearDlg then pcall(function() snippetClearDlg.dismiss() end); snippetClearDlg = nil end
              if snippetsDlg then pcall(function() snippetsDlg.dismiss() end); snippetsDlg = nil end
              showVoiceSnippetsDialog()
            end, 1),
            btn(t("No"), "#4CAF50", function()
              vibrate()
              if snippetClearDlg then pcall(function() snippetClearDlg.dismiss() end); snippetClearDlg = nil end
            end, 1),
          },
        })
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        if snippetsDlg then pcall(function() snippetsDlg.dismiss() end); snippetsDlg = nil end
      end, 1),
    },
  })

  local visibleEntries = entries
  local visibleKeys = keyList
  if #entries > 0 then
    snippet_list_view.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, entries))
    pcall(function()
      if snippet_search_box then
        snippet_search_box.addTextChangedListener({
          onTextChanged = function(seqText)
            local q = trim(tostring(seqText or "")):lower()
            local filtered = {}
            local filteredKeys = {}
            for idx, row in ipairs(entries) do
              if q == "" or row:lower():find(q, 1, true) then
                table.insert(filtered, row)
                table.insert(filteredKeys, keyList[idx])
              end
            end
            visibleEntries = filtered
            visibleKeys = filteredKeys
            snippet_list_view.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, filtered))
          end,
        })
      end
    end)
    snippet_list_view.setOnItemClickListener({
      onItemClick = function(_, _, position, _)
        local rowStr = visibleEntries[position + 1]
        if not rowStr then return end
        local trigKey = visibleKeys[position + 1] or rowStr:match("^(.-) → ")
        if trigKey then
          if snippetActionDlg then pcall(function() snippetActionDlg.dismiss() end); snippetActionDlg = nil end
          snippetActionDlg = dlgCreate(trigKey, {
            LinearLayout,
            orientation = LinearLayout.VERTICAL,
            layout_width = "fill",
            layout_height = "wrap_content",
            padding = "16dp",
            backgroundColor = "#0F172A",
            {
              TextView,
              text = rowStr,
              layout_width = "fill",
              layout_height = "wrap_content",
              textColor = "#F8FAFC",
              backgroundColor = "#1E293B",
              padding = "12dp",
              textSize = 14,
            },
            btn(t("Edit Snippet"), "#0284C7", function()
              vibrate()
              if snippetActionDlg then pcall(function() snippetActionDlg.dismiss() end); snippetActionDlg = nil end
              showAddSnippetDialog(trigKey, snippets[trigKey] or "")
            end),
            btn(t("Delete Snippet"), "#DC2626", function()
              vibrate()
              snippets[trigKey] = nil
              saveVoiceSnippets(snippets)
              service.speak(t("Snippet deleted"))
              if snippetActionDlg then pcall(function() snippetActionDlg.dismiss() end); snippetActionDlg = nil end
              if snippetsDlg then pcall(function() snippetsDlg.dismiss() end); snippetsDlg = nil end
              showVoiceSnippetsDialog()
            end),
            btn(t("Back"), "#475569", function()
              vibrate()
              if snippetActionDlg then pcall(function() snippetActionDlg.dismiss() end); snippetActionDlg = nil end
            end),
          })
        end
      end,
    })
  else
    snippet_list_view.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, { t("No snippets saved yet") }))
  end
end

function showDictationStatsDialog()
  if statsDlg then
    pcall(function() statsDlg.dismiss() end)
    statsDlg = nil
  end
  local st = loadDictationStats()
  local styleRows = {}
  for sId, cnt in pairs(st.styleCounts or {}) do
    table.insert(styleRows, { id = sId, count = cnt })
  end
  table.sort(styleRows, function(a, b) return a.count > b.count end)
  local topStyleLines = {}
  for i = 1, math.min(3, #styleRows) do
    local sName = (type(getTextStyleDisplayLabel) == "function" and getTextStyleDisplayLabel(styleRows[i].id)) or styleRows[i].id
    table.insert(topStyleLines, tostring(i) .. ". " .. tostring(sName) .. ": " .. tostring(styleRows[i].count))
  end
  local topStyleSummary = (#topStyleLines > 0) and table.concat(topStyleLines, "\n") or t("No dictations recorded yet")

  local avgWords = 0
  if (st.totalDictations or 0) > 0 then
    avgWords = math.floor(((st.totalWords or 0) / st.totalDictations) * 10 + 0.5) / 10
  end

  local summaryText = t("Today") .. " (" .. tostring(st.todayDate or os.date("%Y-%m-%d")) .. "): "
    .. tostring(st.todayDictations or 0) .. " " .. t("Total Dictations") .. ", "
    .. tostring(st.todayWords or 0) .. " " .. t("Total Words")
    .. "\n\n" .. t("Total Dictations") .. ": " .. tostring(st.totalDictations or 0)
    .. "\n" .. t("Total Words") .. ": " .. tostring(st.totalWords or 0)
    .. "\n" .. t("Average Words per Dictation") .. ": " .. tostring(avgWords)
    .. "\n" .. t("Total Characters") .. ": " .. tostring(st.totalCharacters or 0)
    .. "\n" .. t("AI Enhancements") .. ": " .. tostring(st.aiEnhancements or 0)
    .. "\n" .. t("Voice Dictations") .. ": " .. tostring(st.voiceDictations or 0)
    .. "   " .. t("Clipboard Actions") .. ": " .. tostring(st.clipboardActions or 0)
    .. "\n\n" .. t("Top Used Styles") .. ":\n" .. topStyleSummary

  statsDlg = dlgCreate(t("Dictation Statistics"), {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "16dp",
      {
        TextView,
        text = summaryText,
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        padding = "14dp",
        textSize = 14,
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "14dp",
        btn(t("Export"), "#0284C7", function()
          vibrate()
          ensureDirExists(dataDir)
          local expPath = tostring(dataDir or "") .. "dictation_stats_export.txt"
          local f = io.open(expPath, "w")
          if f then
            f:write(summaryText .. "\n")
            f:close()
          end
          pcall(function() service.copy(summaryText) end)
          service.speak(t("Statistics copied and exported to Downloads folder"))
        end, 1),
        btn(t("Reset Stats"), "#DC2626", function()
          vibrate()
          saveDictationStats({
            totalDictations = 0,
            totalWords = 0,
            totalCharacters = 0,
            aiEnhancements = 0,
            voiceDictations = 0,
            clipboardActions = 0,
            todayDate = os.date("%Y-%m-%d"),
            todayDictations = 0,
            todayWords = 0,
            styleCounts = {},
          })
          service.speak(t("Statistics reset"))
          showDictationStatsDialog()
        end, 1),
        btn(t("Back"), "#475569", function()
          vibrate()
          if statsDlg then pcall(function() statsDlg.dismiss() end); statsDlg = nil end
        end, 1),
      },
    },
  })
end

function showConfirmationDialog()
  resetConfirmDlg = dlgCreate(t("Alert:"), {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#800080",
    {
      LinearLayout,
      orientation = "vertical",
      layout_width = "fill",
      layout_height = "wrap_content",
      {
        TextView,
        text = t("Do you want to clear all settings?"),
        layout_width = "wrap_content",
        layout_height = "wrap_content",
        textColor = "#FFFFFF",
        textSize = 12,
        padding = "10dp",
      },
      btn(t("Yes"), "#4CAF50", function()
        vibrate()
        clearAllSettings()
        service.speak(t("Settings have been reset."))
        resetConfirmDlg.dismiss()
        pcall(function() if subSettingsDlg then subSettingsDlg.dismiss() end end)
        pcall(function() if settingsMainDlg then settingsMainDlg.dismiss() end end)
      end),
      btn(t("Back"), "#475569", function()
        vibrate()
        resetConfirmDlg.dismiss()
      end),
    },
  })
end

function dismissOpenDialogs()
  speechLoopEpoch = (speechLoopEpoch or 0) + 1
  local dialogs = {
    subSettingsDlg, settingsMainDlg, actionPickerDlg, actionMenuDlg, updateDlg,
    textStyleDlg, customStyleDlg, customStyleItemDlg, presetsDlg, presetItemDlg, presetEditDlg,
    appRulesDlg, appRuleItemDlg, appRuleEditDlg, historyDlg, historyItemDlg, historyClearConfirmDlg,
    chatDlg, developersdlg, dialog,
    resetConfirmDlg, openingConfigDlg, customApiDlg, contextInputDlg,
    backupDlg, addWordDlg, wordDictDlg, wordActionDlg, clearWordsConfirmDlg, deleteWordConfirmDlg, emojiDlg,
    insertModeDlg, previewDlg,
    snippetsDlg, snippetAddDlg, snippetActionDlg, snippetClearDlg, personaDlg, statsDlg, presetQuickDlg,
    welcomeDlg, helpMainDlg, helpCategoryDlg, helpTopicDlg, aiHealthDlg, restorePreviewDlg,
  }
  for _, d in ipairs(dialogs) do
    pcall(function() if d then d.dismiss() end end)
  end
end

local tapTicker = nil

function checkOpeningConfiguration()
  local now = os.time()
  local cfg = settings.openingConfiguration
  if cfg == "text_box_not_available" then
    local ed = getEditTextSafe()
    if ed == nil then
      return "settings_no_ticker"
    end
    return "app"
  end
  if cfg == "focus_not_on_text_box" then
    local okCls, clsName = pcall(function() return node and node.className end)
    if okCls and clsName == "android.widget.EditText" then
      return "app"
    end
    return "settings_no_ticker"
  end
  if cfg == "text_box_available_double_tap" then
    local ed = getEditTextSafe()
    if ed == nil then
      service.speak(t("Text box is not available on the screen."))
      return "no_action"
    end
    local okLong, lastTap = pcall(function() return prefs.getLong("last_tap_time", 0) end)
    local prevTap = okLong and tonumber(lastTap) or (tonumber(getPrefString("last_tap_time", "0")) or 0)
    if (now - prevTap) <= 3 then
      local okPut = pcall(function()
        prefsEditor.putLong("last_tap_time", 0)
        prefsEditor.apply()
      end)
      if not okPut then save("last_tap_time", "0") end
      return "settings_immediate"
    end
    local okPutNow = pcall(function()
      prefsEditor.putLong("last_tap_time", now)
      prefsEditor.apply()
    end)
    if not okPutNow then save("last_tap_time", tostring(now)) end
    return "app"
  end
  return "settings"
end

function startApp()
  loadWordDictionary()
  pcall(detectActivePackageName, nil)
  if settings.useCustomMode then
    showOptionsDialog()
  else
    startSpeechRecognition()
  end
end

function safeChatDialog()
  if type(showChatDialog) == "function" then
    showChatDialog()
  else
    service.speak(t("Chat feature is not available"))
  end
end

local function openSettingsWithFeedback(playSoundOnly)
  if not playSoundOnly then
    vibrate()
  end
  if settings.playSettingsSound then
    PlaySound("S M.mp3")
  end
  showSettings()
end

if _G.__QAD_RESTART_TO_SETTINGS then
  _G.__QAD_RESTART_TO_SETTINGS = nil
  initTTS()
  openSettingsWithFeedback(true)
  service.postSpeak(200, t("Quick AI Dictation restarted"))
  return true
end

initTTS()
if not settings.welcomeCompleted and type(showWelcomeDialog) == "function" then
  vibrate()
  if settings.playSettingsSound then
    PlaySound("S M.mp3")
  end
  showWelcomeDialog(true)
  return true
end
local openAction = checkOpeningConfiguration()
if openAction == "settings_no_ticker" then
  openSettingsWithFeedback()
elseif openAction == "settings_immediate" then
  if tapTicker then
    tapTicker.stop()
    tapTicker = nil
  end
  openSettingsWithFeedback()
elseif openAction == "settings" then
  if tapTicker then
    tapTicker.stop()
    openSettingsWithFeedback()
    tapTicker = nil
    return true
  end
  tapTicker = Ticker()
  tapTicker.Period = 3000
  tapTicker.onTick = function()
    if tapTicker then
      tapTicker.stop()
      tapTicker = nil
    end
  end
  tapTicker.start()
  openSettingsWithFeedback()
elseif openAction == "app" then
  if tapTicker then
    tapTicker.stop()
    tapTicker = nil
    return true
  end
  tapTicker = Ticker()
  tapTicker.Period = 3000
  tapTicker.onTick = function()
    if tapTicker then
      tapTicker.stop()
      tapTicker = nil
    end
  end
  tapTicker.start()
  startApp()
elseif openAction == "no_action" then
  return true
end
