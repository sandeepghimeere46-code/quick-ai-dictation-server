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
import("android.net.Uri")
import("com.androlua.Ticker")
import("android.media.MediaPlayer")
import("java.io.*")
import("java.util.Locale")
import("android.hardware.*")
import("android.os.PowerManager")
local tbl3 = this
if not tbl3 then
  tbl3 = service
end
context = tbl3
tbl3 = context.getSharedPreferences("quick_ai_dictation_prefs", Context.MODE_PRIVATE)
local v27 = tbl3.edit()
local v36 = (package.searchpath("main", package.path) or ""):match("(.*)main%.lua") or "/sdcard/解说/Plugins/Quick AI Dictation/"
local text4 = "/storage/emulated/0/Download/Quick AI Dictation/"
languageCodes = dofile(v36 .. "lang.lua")
dofile(v36 .. "c_w_a.lua")
dofile(v36 .. "l_l.lua")
dofile(v36 .. "devs.lua")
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
  local trimmed = tostring(name or ""):match("^%s*(.-)%s*$")
  if isDefaultAIModelValid(trimmed) then
    return trimmed
  end
  return DEFAULT_PROVIDER_NAME
end

local function getAIModelOptions()
  return DEFAULT_AI_MODELS
end

local v37 = {
  selectedLanguage = tbl3.getString("selected_language", "English (United States)"),
  selectedTargetLanguage = tbl3.getString("selected_target_language", "English (United States)"),
  selectedModel = normalizeDefaultAIModel(tbl3.getString("selected_model", DEFAULT_PROVIDER_NAME)),
  copyToClipboard = tbl3.getBoolean("copy_to_clipboard", false),
  useAIMode = tbl3.getBoolean("use_ai_mode", true),
  addEmoji = tbl3.getBoolean("add_emoji", true),
  selectiveEmojiMode = tbl3.getBoolean("selective_emoji_mode", false),
  playSound = tbl3.getBoolean("play_sound", true),
  vibrateOnStartEnd = tbl3.getBoolean("vibrate_on_start_end", true),
  translateText = tbl3.getBoolean("translate_text", false),
  selectedMode = tbl3.getString("selected_mode", "normal"),
  customStylePrompt = tbl3.getString("custom_style_prompt", ""),
  recentTextStyles = tbl3.getString("recent_text_styles", ""),
  applyStyleInChat = tbl3.getBoolean("apply_style_in_chat", false),
  smartEmojiGuard = tbl3.getBoolean("smart_emoji_guard", true),
  useContinuousVoiceDictation = tbl3.getBoolean("use_continuous_voice_dictation", false),
  useCustomMode = tbl3.getBoolean("use_custom_mode", false),
  provideContextForAI = tbl3.getBoolean("provide_context_for_ai", false),
  announceTTS = tbl3.getBoolean("announce_tts", true),
  useCustomAPI = tbl3.getBoolean("use_custom_api", false),
  customBaseUrl = tbl3.getString("custom_base_url", ""),
  customApiKey = tbl3.getString("custom_api_key", tbl3.getString("custom_gemini_api", "")),
  customModel = tbl3.getString("custom_model", "gpt-4o-mini"),
  customFallbackBaseUrl = tbl3.getString("custom_fallback_base_url", ""),
  customFallbackApiKey = tbl3.getString("custom_fallback_api_key", ""),
  customFallbackModel = tbl3.getString("custom_fallback_model", "gpt-4o-mini"),
  fallbackToDefaultAI = tbl3.getBoolean("fallback_to_default_ai", true),
  currentUILang = tbl3.getString("selected_ui_language", "English"),
  openingConfiguration = tbl3.getString("opening_configuration", "text_box_not_available"),
  playSettingsSound = tbl3.getBoolean("play_settings_sound", true),
  customActionMenuJson = tbl3.getString("custom_action_menu_json", ""),
  autoCheckUpdates = tbl3.getBoolean("auto_check_updates", true),
}
local text = false
v37.autoCopyWhenTextBoxUnavailable = tbl3.getBoolean("auto_copy_when_textbox_unavailable", false)
settings = v37
local oc = settings.openingConfiguration
if oc:find(",") or oc == "apply_for_all" or oc == "always_show_options_menu" then
  settings.openingConfiguration = "text_box_not_available"
  save("opening_configuration", settings.openingConfiguration)
end
v37 = {}
v38 = nil
text5 = nil
text = nil
local v = nil
local v2 = nil
translationStrings = {}
maxRecentLanguages = 20
recentLanguages = {}
local tbl = nil
local val = nil
local tbl2 = nil
local v3 = nil
local v4 = nil
local v5 = nil
local v6 = nil
local v7 = nil
local v8 = nil
local v9 = nil
local v10 = nil
local v11 = nil
local v12 = nil
local v13 = nil
local v14 = nil
local v15 = nil
local v16 = nil
function t(arg, arg2)
  local v40 = translationStrings
  if v40 then
    v40 = translationStrings[arg]
  end
  v40 = arg2 or v40
  if not v40 and not arg2 then
    v40 = arg
  end
  return v40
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

local function ensureDirExists(dirPath)
  pcall(function()
    if File then
      local f = File(dirPath)
      if f and not f.exists() then
        f.mkdirs()
      end
    end
  end)
end

local function releaseWakeLockSafe()
  pcall(function()
    if v2 and v2.isHeld and v2.isHeld() then
      v2.release()
    end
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
  return tostring(arg):gsub("%s*([%.%?%,!])%s*", "%1 "):gsub("%s*([%.%?%,!])$", "%1"):gsub("%s+$", "")
end

function urlEncode(arg)
  return tostring(arg):gsub("\n", "\r\n"):gsub("([^%w %-%_%.%~])", function(arg2)
    local v44, v45
    v44, v45 = string.byte(arg2)
    return string.format("%%%02X", v44, v45)
  end):gsub(" ", "+")
end

function save(key, value)
  local v40 = type(value)
  if v40 == "boolean" then
    v27.putBoolean(key, value)
  else
    v27.putString(key, tostring(value))
  end
  v27.apply()
end

function dlgCreate(title, layout2)
  local v40 = LuaDialog(this)
  v40.setTitle(title)
  v40.setView(loadlayout(layout2))
  v40.show()
  return v40
end

local function v17(arg)
  vibrate(100)
  service.postSpeak(200, arg)
end

local function v18()
  local v40 = v36 .. "Translation strings/"
  local uiName = tostring(settings.currentUILang or "English")
  if uiName == "pigeon (nigeria)" then
    uiName = "Pigeon (nigeria)"
    settings.currentUILang = uiName
  end
  local text6, v41 = pcall(function()
    return assert(loadfile(v40 .. uiName .. ".lua"))()
  end)
  if text6 and type(v41) == "table" then
    translationStrings = v41
  else
    translationStrings = {}
  end
end

v18()
function initWakeLock()
  pcall(function()
    if not v2 then
      local pm = context.getSystemService(Context.POWER_SERVICE)
      if pm then
        v2 = pm.newWakeLock(PowerManager.SCREEN_BRIGHT_WAKE_LOCK, "SpeechRecognition")
      end
    end
  end)
end

local function acquireWakeLockSafe()
  initWakeLock()
  pcall(function()
    if v2 and v2.isHeld and not v2.isHeld() then
      v2.acquire()
    end
  end)
end

function setUILanguage(arg)
  local v40 = settings
  v40.currentUILang = arg
  v18()
  save("selected_ui_language", arg)
end

local function v19()
  pcall(function()
    if not text5 then
      text5 = context.getSystemService(Context.SENSOR_SERVICE)
      if text5 then
        text = text5.getDefaultSensor(Sensor.TYPE_PROXIMITY)
      end
      if text then
        v = luajava.createProxy("android.hardware.SensorEventListener", {
          onSensorChanged = function(arg)
            pcall(function()
              if arg.sensor.getType() == Sensor.TYPE_PROXIMITY and arg.values[0] < text.getMaximumRange() and v38 then
                v38.stop()
              end
            end)
          end,
          onAccuracyChanged = function(arg, arg2)
          end,
        })
      end
    end
  end)
end

function updateTTS()
  if v38 then
    local langName = (settings.translateText and settings.selectedTargetLanguage) or settings.selectedLanguage
    local code = languageCodes[langName]
    if code then
      local lang, country = code:match("([^-]+)-?([^-]*)")
      local loc = (country and country ~= "") and Locale(lang, country) or Locale(lang)
      v38.setLanguage(loc)
    end
  end
end

local function v20()
  if not v38 then
    v38 = TextToSpeech(context, luajava.createProxy("android.speech.tts.TextToSpeech$OnInitListener", {
      onInit = function(status)
        local v45 = TextToSpeech.SUCCESS
        if status == v45 then
          updateTTS()
          v38.setSpeechRate(1.0)
          v38.setPitch(1.0)
        end
      end,
    }))
  end
  v19()
end

function speakText(msg)
  if settings.announceTTS and v38 and msg and msg ~= "" then
    pcall(function()
      if text5 and text and v then
        text5.registerListener(v, text, SensorManager.SENSOR_DELAY_NORMAL)
      end
      v38.speak(tostring(msg), TextToSpeech.QUEUE_FLUSH, nil)
    end)
  end
end

local function v21()
  if text5 then
    if v then
      text5.unregisterListener(v)
    end
  end
end

function getActiveAIModelName()
  if settings.useCustomAPI then
    local m = trim(settings.customModel or "")
    return (m ~= "" and m) or "gpt-4o-mini"
  end
  return normalizeDefaultAIModel(settings.selectedModel)
end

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
  if url == "" then
    if onError then onError(0, "Base URL empty") end
    return
  end
  local handleResponse = buildResponseHandler(requestedModel, onSuccess, onError)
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

    local function onFailNode(code, errMsg)
      lastCode = code or 0
      lastErr = errMsg or ("HTTP " .. tostring(code))
      tryIndex(idx + 1)
    end

    local function handleNode(code, body)
      if code == 200 and body and trim(body) ~= "" then
        local txt, _, errMsg = extractUnifiedReply(body, activeLabel)
        if txt and txt ~= "" then
          onSuccess(txt, activeLabel)
          return
        end
        onFailNode(code, errMsg or "Empty reply")
        return
      end
      local _, _, errMsg = extractUnifiedReply(body or "", activeLabel)
      onFailNode(code, errMsg or ("HTTP " .. tostring(code)))
    end

    Http.post(ep.url, payload, headers, function(code, body)
      if code == 200 and body and trim(body) ~= "" then
        local txt = extractUnifiedReply(body, activeLabel)
        if txt and txt ~= "" then
          onSuccess(txt, activeLabel)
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

function refreshDefaultAIModels(onDone)
  local models = getAIModelOptions()
  local pending = #DEFAULT_FAILOVER_ENDPOINTS
  local healthy = 0
  if pending == 0 then
    if onDone then onDone(true, models, DEFAULT_PROVIDER_NAME, 0, 0) end
    return
  end
  for _, ep in ipairs(DEFAULT_FAILOVER_ENDPOINTS) do
    local payloadTbl = {
      messages = { { role = "user", content = "OK" } },
    }
    if ep.model then
      payloadTbl.model = ep.model
    end
    local payload = cjson.encode(payloadTbl)
    Http.post(ep.url, payload, { ["Content-Type"] = "application/json" }, function(code, body)
      if code == 200 and body and trim(body) ~= "" then
        local txt = extractUnifiedReply(body, DEFAULT_PROVIDER_NAME)
        if txt and txt ~= "" then
          healthy = healthy + 1
        end
      end
      pending = pending - 1
      if pending == 0 and onDone then
        onDone(healthy > 0, models, DEFAULT_PROVIDER_NAME, healthy, #DEFAULT_FAILOVER_ENDPOINTS)
      end
    end)
  end
end

function filterAIResponse(arg)
  if not arg or arg == "" then
    return arg
  end
  for v40, v41 in ipairs({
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
    arg = arg:gsub(v41, "")
  end
  return stripMarkdownSymbols(arg)
end

function extractEmojis(arg)
  local v41, v42, v43, v44
  if not arg then
    return {}
  end
  local tbl4 = {}
  local val3 = 1
  while true do
    v41 = #arg
    if not (val3 <= v41) then
      break
    end
    v42 = arg
    v43 = val3
    v41 = arg.byte(v42, v43)
    if v41 then
      if 240 <= v41 and v41 <= 244 then
        v42 = arg:sub(val3, val3 + 3)
        if #v42 == 4 then
          table.insert(tbl4, v42)
          val3 = val3 + 4
        else
          val3 = val3 + 1
        end
      elseif 226 <= v41 and v41 <= 239 then
        v44 = val3
        v42 = arg:sub(v44, val3 + 2)
        v43 = #v42
        if v43 == 3 then
          v43 = arg:byte(val3 + 1)
          v44 = arg:byte(val3 + 2)
          if v43 and v44 and 128 <= v43 and v43 <= 191 and 128 <= v44 and v44 <= 191 then
            table.insert(tbl4, v42)
          end
        end
        val3 = val3 + 3
      else
        val3 = val3 + 1
      end
    else
      val3 = val3 + 1
    end
  end
  return tbl4
end

function showEmojiSelectionDialog(inputText, extra, onDone)
  local v40
  local v45 = extractEmojis(inputText)
  local v46 = #v45
  if v46 == 0 then
    v46 = onDone
    v46(inputText)
    return
  end
  v46 = {}
  local v47 = {}
  for v51, v52 in ipairs(v45) do
    v40 = v47[v52]
    if not v40 then
      table.insert(v46, v52)
      v47[v52] = true
    end
  end
  if #v46 == 0 then
    onDone(inputText)
    return
  end
  local v48 = {}
  for v51, v52 in ipairs(v46) do
    table.insert(v48, v52)
  end
  v16 = dlgCreate(t("Emoji Selection"), {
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
        local v54, v56, val6, val7
        vibrate()
        local v52 = extra
        local v53 = emoji_listview.getCheckedItemPositions()
        if v53 then
          val6 = 0
          v54 = v53.size() - 1
          val7 = 1
          for v59 = val6, v54, val7 do
            v56 = v53.get(v59)
            if v56 then
              v52 = v52 .. (" ") .. v46[v59 + 1]
            end
          end
        end
        v16.dismiss()
        onDone(v52)
      end, 1),
      btn(t("Keep All"), "#4CAF50", function()
        vibrate()
        v16.dismiss()
        onDone(inputText)
      end, 1),
      btn(t("Remove All"), "#F44336", function()
        vibrate()
        v16.dismiss()
        onDone(extra)
      end, 1),
    },
  })
  emoji_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_multiple_choice, v48))
  emoji_listview.setChoiceMode(ListView.CHOICE_MODE_MULTIPLE)
  local tbl4 = 0
  local v39 = #v46 - 1
  v40 = 1
  for v51 = tbl4, v39, v40 do
    emoji_listview.setItemChecked(v51, true)
  end
end

local function deliverOutputText(targetNode, outputText)
  local nodeToUse = targetNode or (pcall(function() return service.getEditText() end) and service.getEditText())
  local inserted = false
  if nodeToUse then
    local okIns = pcall(function()
      service.insert(nodeToUse, outputText)
    end)
    inserted = okIns
  end
  if not inserted and settings.autoCopyWhenTextBoxUnavailable then
    pcall(function() service.copy(outputText) end)
    service.speak(t("Text copied to clipboard because text box is not available"))
    speakText(outputText)
    return false
  end
  if settings.copyToClipboard then
    pcall(function() service.copy(outputText) end)
  end
  return true
end

function enhanceResult(arg, arg2)
  if not arg2 then
    arg = filterAIResponse(arg) or ""
    arg = fixPunct(arg)
    local ed = service.getEditText()
    local nl = tbl3.getString("new_line_option", "nothing")
    if nl == "space" then
      arg = arg .. " "
    elseif nl == "new line" then
      arg = arg .. "\n"
    end
    if settings.selectiveEmojiMode and settings.addEmoji and settings.useAIMode then
      local emojis = extractEmojis(arg)
      if #emojis > 0 then
        local stripped = arg
        for _, em in ipairs(emojis) do
          stripped = stripped:gsub(em, "")
        end
        showEmojiSelectionDialog(arg, stripped:gsub("%s+", " "):gsub("^%s*(.-)%s*$", "%1"), function(finalText)
          if deliverOutputText(ed, finalText) then
            speakText(finalText)
          end
          releaseWakeLockSafe()
        end)
        return
      end
    end
    if not deliverOutputText(ed, arg) then
      releaseWakeLockSafe()
      return
    end
  end
  speakText(arg)
  releaseWakeLockSafe()
end

local function v22(arg)
  return arg:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1")
end

local function v23(arg)
  local flag, v39, v40, v41, v42, v43, v44, v54, v55
  if not arg or arg == "" then
    return arg
  end
  for v57, v58 in pairs(v37) do
    v54 = v22(v57)
    v55 = arg:lower()
    v39 = v22(v57:lower())
    v40 = 1
    while true do
      v43 = v39
      v44 = v40
      flag = true
      v41, v42 = v55:find(v43, v44, true)
      if not v41 then
        break
      end
      v43 = arg:sub(v41, v42)
      arg = arg:sub(1, v41 - 1) .. v58 .. arg:sub(v42 + 1)
      v55 = arg:lower()
      v40 = v41 + string.len(v58)
    end
  end
  return arg
end

local function v24(arg, arg2, arg3)
  local v44, text9, v45, text10, v39, v46
  if not arg or arg == "" then
    text9 = "Error! No text to enhance."
    service.speak(t(text9))
    return
  end
  arg = arg:gsub("^%l", string.upper)
  arg = fixPunct(arg)
  arg = v23(arg)
  local v43 = 0
  v44, text9, v45 = arg:gmatch("%S+")
  for v47 in v44, text9, v45 do
    v43 = v43 + 1
  end
  if v43 == 1 and normalizeTextStyle(settings.selectedMode) == "normal" then
    v44 = settings.translateText
    if not v44 then
      v44 = service.getEditText()
      if not v44 then
        text9 = settings
        text9 = text9.autoCopyWhenTextBoxUnavailable
        if text9 then
          text9 = service
          text9 = text9.copy
          v45 = arg
          text9(v45)
          text9 = service
          text9 = text9.speak
          v45 = t
          text10 = "Text copied to clipboard because text box is not available"
          v45 = v45(text10)
          text9(v45)
          text9 = speakText
          v45 = arg
          text9(v45)
          return
        end
      end
      if v44 then
        text9 = service
        text9 = text9.insert
        v45 = v44
        text10 = arg
        text9(v45, text10)
      end
      text9 = speakText
      v45 = arg
      text9(v45)
      text9 = settings
      text9 = text9.copyToClipboard
      if text9 then
        text9 = service
        text9 = text9.copy
        v45 = arg
        text9(v45)
      end
      return
    end
  end
  if settings.useAIMode then
    acquireWakeLockSafe()
    local activeStyleId = normalizeTextStyle(settings.selectedMode)
    local shouldForceEmojis = settings.addEmoji
    if shouldForceEmojis and (settings.smartEmojiGuard ~= false) and isEmojiSuppressedStyle(activeStyleId) then
      shouldForceEmojis = false
    end
    v44 = (arg2 ~= "") and ("The context of the text is: " .. arg2 .. "\n") or ""
    v46 = shouldForceEmojis and "Incorporate suitable emojis where they add value.\n" or "Preserve any existing emojis in the input if appropriate, but do not add new decorative emojis.\n"
    v39 = getTextStyleInstruction(activeStyleId)
    local noMarkdownRule = "Use plain text ONLY. NEVER use Markdown formatting, asterisks (*), double asterisks (**), hashtags (#), bullet points, or backticks.\n"
    if settings.translateText and arg3 then
      text10 = "Your task is to translate and refine the following text with excellent grammar and punctuation. "
      text9 = v44 .. text10 .. v46 .. v39 .. noMarkdownRule .. ("Deliver the complete translation in ") .. arg3 .. (".\n") .. (" properly maintain the dialect of the text in translation language, Output ONLY the final result—never include introductions, explanations, or phrases like 'Here is the refined text' or 'Here is the enhanced content'.\nNo disclaimers, refusals, or meta-commentary are permitted.\n\nText:\n") .. arg
    else
      text10 = "Your task is to polish and enhance the following text with excellent grammar and punctuation. Present the refined text in the same language as the input text. "
      text9 = v44 .. text10 .. v46 .. v39 .. noMarkdownRule .. ("Output ONLY the final result—never include introductions, explanations, or phrases like 'Here is the refined text' or 'Here is the enhanced content'.\nNo disclaimers, refusals, or meta-commentary are permitted.\n\nText:\n") .. arg
    end
    requestUnifiedAI(text9, function(replyText)
      enhanceResult(replyText, false)
    end, function(errCode, errReason)
      releaseWakeLockSafe()
      local detail = trim(tostring(errReason or ""))
      if detail ~= "" then
        service.speak(t("Error! Please try again.") .. " (" .. detail .. ")")
      else
        service.speak(t("Error! Please try again."))
      end
    end)
  else
    local ed = service.getEditText()
    if deliverOutputText(ed, arg) then
      speakText(arg)
    end
  end
end

local function v25(arg, arg2)
  if settings.provideContextForAI and settings.useAIMode then
    v9 = dlgCreate(t("Enter Your Context"), {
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
          local v47 = trim(tostring(context_input.getText()))
          v9.dismiss()
          v24(arg, v47, arg2)
        end, 1),
        btn(t("Cancel"), "#F44336", function()
          vibrate()
          v9.dismiss()
          v24(arg, "", arg2)
        end, 1),
      },
    })
  else
    v24(arg, "", arg2)
  end
end

handleCommand = v25
function v25(arg, arg2, onTextCallback)
  local v40 = settings.vibrateOnStartEnd
  if v40 then
    v40 = vibrate
    v40(85)
  end
  v40 = settings.playSound
  if v40 then
    v40 = service
    v40 = v40.playSoundTick
    v40()
  end
  acquireWakeLockSafe()
  local okSR, recognizer = pcall(function() return SpeechRecognizer.createSpeechRecognizer(this) end)
  if not okSR or not recognizer then
    releaseWakeLockSafe()
    service.speak(t("Speech recognition is not available on this device"))
    return
  end
  v40 = recognizer
  local val3 = luajava.createProxy("android.speech.RecognitionListener", {
    onResults = function(arg3)
      local v44 = arg3.getParcelableArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
      if v44 and v44.size() > 0 then
        local recognized = tostring(v44.get(0) or "")
        if type(onTextCallback) == "function" then
          onTextCallback(recognized)
        else
          local val4 = nil
          if settings.translateText then
            if arg == settings.selectedLanguage then
              val4 = settings.selectedTargetLanguage
            elseif arg == settings.selectedTargetLanguage then
              val4 = settings.selectedLanguage
            end
          end
          handleCommand(recognized, val4)
          if arg2 and settings.useContinuousVoiceDictation then
            local nextLang = (arg == settings.selectedTargetLanguage and settings.selectedTargetLanguage) or settings.selectedLanguage
            v25(nextLang, true)
          end
        end
      end
      if settings.playSound then
        pcall(function() service.playSoundTick() end)
      end
      pcall(function() v40.destroy() end)
      if settings.vibrateOnStartEnd then
        vibrate(87)
      end
      v21()
      releaseWakeLockSafe()
    end,
    onError = function(arg3)
      service.speak(t("Error! Please try again."))
      pcall(function() v40.destroy() end)
      if settings.playSound then
        pcall(function() service.playSoundTick() end)
      end
      if settings.vibrateOnStartEnd then
        vibrate(87)
      end
      v21()
      releaseWakeLockSafe()
    end,
  })
  local okListen = pcall(function()
    local text6 = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
    text6.putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
    text6.putExtra(RecognizerIntent.EXTRA_LANGUAGE, languageCodes[arg])
    text6.putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, this.getPackageName())
    v40.setRecognitionListener(val3)
    v40.startListening(text6)
  end)
  if not okListen then
    pcall(function() v40.destroy() end)
    releaseWakeLockSafe()
    service.speak(t("Could not start speech recognition"))
  end
end

function startChatVoiceInput(onTextCallback)
  v25(settings.selectedLanguage, false, onTextCallback)
end

function startSpeechRecognition()
  v25(settings.selectedLanguage, true)
end

function startTargetLanguageSpeechRecognition()
  v25(settings.selectedTargetLanguage, true)
end

function enhanceTextInSourceLanguage()
  task(5, function()
    local v44 = nil
    local v43 = service.getEditText()
    if v43 then
      if type(v43) == "android.view.accessibility.AccessibilityNodeInfo" and service.hasNodeInfoText(v43) and v43.text then
        v44 = v43.text
      end
      if v44 then
        v44 = trim(tostring(v44))
      end
      if v44 and v44 ~= "" and v44:len() > 0 then
        local targetLang = (settings.translateText and settings.selectedTargetLanguage) or nil
        handleCommand(v44, targetLang)
        service.clear(v43)
        service.speak(t("Please wait... enhancing the text in source language"))
      else
        service.speak(t("Error! No text to enhance."))
      end
    end
  end)
end

function enhanceTextInTargetLanguage()
  task(5, function()
    local v44 = nil
    local v43 = service.getEditText()
    if v43 then
      if type(v43) == "android.view.accessibility.AccessibilityNodeInfo" and service.hasNodeInfoText(v43) and v43.text then
        v44 = v43.text
      end
      if v44 then
        v44 = trim(tostring(v44))
      end
      if v44 and v44 ~= "" and v44:len() > 0 then
        local targetLang = (settings.translateText and settings.selectedLanguage) or nil
        handleCommand(v44, targetLang)
        service.clear(v43)
        service.speak(t("Please wait... enhancing the text in target language"))
      else
        service.speak(t("Error! No text to enhance."))
      end
    end
  end)
end

function loadRecent()
  local v40 = tbl3.getString("recent_languages", "")
  if v40 ~= "" then
    for v45 in v40:gmatch("[^,]+") do
      table.insert(recentLanguages, v45)
    end
  end
end

local function v26()
  save("recent_languages", table.concat(recentLanguages, ","))
end

function addRecent(arg)
  for v47, v48 in ipairs(recentLanguages) do
    if v48 == arg then
      table.remove(recentLanguages, v47)
      break
    end
  end
  table.insert(recentLanguages, 1, arg)
  local v40 = #recentLanguages
  local v41 = maxRecentLanguages
  if v40 > v41 then
    table.remove(recentLanguages)
  end
  v26()
end

local function v28()
  v37 = {}
  ensureDirExists(text4)
  local tbl4 = io.open(text4 .. "word_dictionary.txt", "r")
  if tbl4 then
    for v44 in tbl4:lines() do
      local v42, v43 = v44:match("(.+)|(.+)")
      if v42 and v43 then
        v37[v42] = v43
      end
    end
    tbl4:close()
  end
end

local function v29()
  ensureDirExists(text4)
  local v41 = io.open(text4 .. "word_dictionary.txt", "w")
  if v41 then
    for v48, v49 in pairs(v37) do
      v41:write(v48 .. "|" .. v49 .. "\n")
    end
    v41:close()
  end
end

function showCustomAPIDialog()
  v8 = dlgCreate(t("Custom API Configuration"), {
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
          service.speak("Please enter Fallback Base URL first")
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
            service.speak("Please enter Base URL first")
            return
          end
          service.speak(t("Testing API key..."))
          testCustomAPI(u, k, m)
        end, 1),
        btn(t("Cancel"), "#475569", function()
          vibrate()
          v8.dismiss()
        end, 1),
        btn(t("OK"), "#16A34A", function()
          vibrate()
          local u = trim(tostring(custom_base_url_input.getText()))
          local k = trim(tostring(custom_api_key_input.getText()))
          local m = trim(tostring(custom_model_input.getText()))
          local fu = trim(tostring(custom_fallback_base_url_input.getText()))
          local fk = trim(tostring(custom_fallback_api_key_input.getText()))
          local fm = trim(tostring(custom_fallback_model_input.getText()))
          local fbDefault = custom_fallback_default_switch and custom_fallback_default_switch.isChecked() or false
          if u == "" and fu == "" and not fbDefault then
            service.speak("Please enter Base URL first")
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
          v8.dismiss()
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
  { id = "text_style", labelKey = "Change Text Style", defaultLabel = "Change Text Style", color = "#0D9488" },
  { id = "check_updates", labelKey = "Check for Updates & What's New", defaultLabel = "Check for Updates & What's New", color = "#0284C7" },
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
  local raw = tbl3.getString("custom_action_menu_json", "")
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

local function runActionMenuItem(id)
  if id == "dictate_src" then
    startSpeechRecognition()
  elseif id == "dictate_tgt" then
    startTargetLanguageSpeechRecognition()
  elseif id == "enhance_src" then
    enhanceTextInSourceLanguage()
  elseif id == "enhance_tgt" then
    enhanceTextInTargetLanguage()
  elseif id == "text_style" then
    showTextStyleDialog()
  elseif id == "check_updates" then
    showUpdateAndWhatsNewDialog()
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
  local v40 = {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "10dp",
  }
  local shownCount = 0
  for _, entry in ipairs(config) do
    if entry.enabled then
      local def = findActionMenuDef(entry.id)
      local itemId = entry.id
      local bgColor = (def and def.color) or "#334155"
      shownCount = shownCount + 1
      table.insert(v40, {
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
          val.dismiss()
          runActionMenuItem(itemId)
        end,
      })
    end
  end
  if shownCount == 0 then
    table.insert(v40, {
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
        val.dismiss()
        showSettings()
      end,
    })
  end
  table.insert(v40, {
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
      val.dismiss()
    end,
  })
  local scrollWrap = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    v40,
  }
  val = LuaDialog(this)
  val.setView(loadlayout(scrollWrap))
  val.setTitle(t("Actions Menu:"))
  val.show()
end

local actionMenuDlg = nil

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
              v17(t("Already at top"))
              return
            end
            local tmp = config[itemIndex - 1]
            config[itemIndex - 1] = config[itemIndex]
            config[itemIndex] = tmp
            saveActionMenuConfig(config)
            v17(t("Moved up"))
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
              v17(t("Already at bottom"))
              return
            end
            local tmp = config[itemIndex + 1]
            config[itemIndex + 1] = config[itemIndex]
            config[itemIndex] = tmp
            saveActionMenuConfig(config)
            v17(t("Moved down"))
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
              v17(t("Action label updated"))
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
    v17(t("Action menu reset to default"))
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
            v17(t("At least one action must stay enabled"))
            return
          end
          vibrate()
          config[idxRef].enabled = isChecked
          saveActionMenuConfig(config)
          v17(lblRef .. " " .. (isChecked and t("enabled") or t("disabled")))
        end,
      })
    end
  end
end

function PlaySound(arg)
  pcall(function()
    local soundPath = v36 .. "S_S/" .. arg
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

local function bindSettingSwitch(sw, propName, prefKey, onKey, offKey, onChange)
  if not sw then return end
  sw.setOnCheckedChangeListener({
    onCheckedChanged = function(_, isChecked)
      vibrate()
      settings[propName] = isChecked
      save(prefKey, isChecked)
      if onChange then
        onChange(isChecked)
      end
      v17(isChecked and t(onKey) or t(offKey))
    end,
  })
end

local function makeSwitchItem(idName, labelKey, checkedVal, enabledVal)
  local item = {
    Switch,
    id = idName,
    text = t(labelKey),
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

function showGeneralSettingsDialog()
  local newLineChoices = { t("nothing"), t("space"), t("new line") }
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
      makeSwitchItem("copy_to_clipboard_switch", "Copy result text to clipboard", settings.copyToClipboard),
      makeSwitchItem("auto_copy_textbox_unavailable_switch", "Copy result text when text box is unavailable", settings.autoCopyWhenTextBoxUnavailable),
      btn(t("Customize Action Menu"), "#0284C7", function()
        vibrate()
        showCustomizeActionMenuDialog()
      end),
      btn(t("Configuration of Opening Settings"), "#3F51B5", function()
        vibrate()
        showConfigurationDialog()
      end),
      btn(t("Back"), "#475569", function()
        vibrate()
        if tbl2 then tbl2.dismiss() end
      end),
    },
  }
  tbl2 = dlgCreate(t("General Settings"), layout)
  bindSettingSwitch(use_continuous_voice_dictation_switch, "useContinuousVoiceDictation", "use_continuous_voice_dictation", "Continuous voice dictation has been enabled", "Continuous voice dictation has been disabled")
  bindSettingSwitch(use_custom_mode_switch, "useCustomMode", "use_custom_mode", "Custom mode has been enabled", "Custom mode has been disabled")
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
  local nlIdx = ({ nothing = 0, space = 1, ["new line"] = 2 })[tbl3.getString("new_line_option", "nothing")] or 0
  new_line_spinner.setSelection(nlIdx)
  new_line_spinner.setOnItemSelectedListener({
    onItemSelected = function(_, _, pos, _)
      save("new_line_option", ({ "nothing", "space", "new line" })[pos + 1])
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
        local tmpSrc = settings.selectedLanguage
        settings.selectedLanguage = settings.selectedTargetLanguage
        settings.selectedTargetLanguage = tmpSrc
        source_language_button.setText(t("Selected source language:") .. " " .. settings.selectedLanguage)
        target_language_button.setText(t("Selected target language:") .. " " .. settings.selectedTargetLanguage)
        save("selected_language", settings.selectedLanguage)
        save("selected_target_language", settings.selectedTargetLanguage)
        updateTTS()
        service.speak(string.format(t("Languages have been swapped. The language for dictation is now %s and the language for translation is %s"), settings.selectedLanguage, settings.selectedTargetLanguage))
      end),
      makeSwitchItem("translate_text_switch", "Translate result text", settings.translateText, settings.useAIMode),
      btn(t("Back"), "#475569", function()
        vibrate()
        if tbl2 then tbl2.dismiss() end
      end),
    },
  }
  tbl2 = dlgCreate(t("Language & Translation Settings"), layout)
  target_language_button.setEnabled(settings.translateText)
  bindSettingSwitch(translate_text_switch, "translateText", "translate_text", "Text translation has been enabled", "Text translation has been disabled", function(arg)
    updateTTS()
    target_language_button.setEnabled(arg)
  end)
end

local TEXT_STYLE_CATALOG = {
  { id = "normal", label = "Normal", prompt = "" },
  { id = "academic", label = "Academic", suppressEmoji = true, prompt = "Rewrite the text in a rigorous, scholarly academic tone with precise terminology and clear structure." },
  { id = "casual", label = "Casual", prompt = "Rewrite the text in a relaxed, natural, everyday conversational casual tone." },
  { id = "concise", label = "Concise", prompt = "Rewrite the text to be brief, tight, and concise while preserving every essential point." },
  { id = "creative", label = "Creative", prompt = "Rewrite the text with vivid, imaginative, and creative phrasing while keeping the core meaning." },
  { id = "detailed", label = "Detailed", prompt = "Expand and elaborate on the text clearly with rich, thorough details and smooth transitions." },
  { id = "direct", label = "Direct", prompt = "Rewrite the text in a blunt, clear, and direct manner without unnecessary filler or hedging." },
  { id = "dramatic", label = "Dramatic", prompt = "Rewrite the text in an intense, expressive, and dramatic tone with impactful phrasing." },
  { id = "elegant", label = "Elegant", prompt = "Rewrite the text with graceful, refined, and sophisticated vocabulary and rhythm." },
  { id = "empathetic", label = "Empathetic", prompt = "Rewrite the text with a warm, understanding, and deeply empathetic tone." },
  { id = "formal", label = "Formal", suppressEmoji = true, prompt = "Rewrite the text in a formal, dignified, and standard official register." },
  { id = "friendly", label = "Friendly", prompt = "Rewrite the text in a warm, welcoming, and friendly approachable tone." },
  { id = "humorous", label = "Humorous", prompt = "Rewrite the text with lighthearted wit and natural humor while keeping the message clear." },
  { id = "inspirational", label = "Inspirational", prompt = "Rewrite the text with uplifting, motivating, and inspirational energy." },
  { id = "objective", label = "Objective", suppressEmoji = true, prompt = "Rewrite the text in a neutral, fact-focused, unbiased, and objective manner." },
  { id = "persuasive", label = "Persuasive", prompt = "Rewrite the text to be compelling, convincing, and persuasive." },
  { id = "poetic", label = "Poetic", prompt = "Rewrite the text using lyrical, expressive, and poetic imagery and cadence." },
  { id = "polish", label = "Polish", prompt = "Polish and refine grammar, spelling, punctuation, and clarity while faithfully preserving the speaker's original voice and meaning." },
  { id = "polite", label = "Polite", prompt = "Rewrite the text in a courteous, respectful, and thoughtful polite tone." },
  { id = "professional", label = "Professional", prompt = "Rewrite the text in a polished, clear, workplace-ready professional tone." },
  { id = "sarcastic", label = "Sarcastic", prompt = "Rewrite the text with dry, witty sarcasm while keeping the underlying point recognizable." },
  { id = "simplistic", label = "Simplistic", prompt = "Rewrite the text using very simple, plain, easy-to-understand everyday words and short sentences." },
  { id = "Telegram channel posts, news, articles or something similar", label = "Telegram Posts, News & Articles", prompt = "Reshape the text cleanly for Telegram channel posts, news updates, or structured readable articles." },
  { id = "custom", label = "Custom Style", prompt = "" },
}

local function findTextStyleEntry(modeStr)
  local raw = trim(tostring(modeStr or ""))
  local low = raw:lower()
  for _, entry in ipairs(TEXT_STYLE_CATALOG) do
    if entry.id:lower() == low or entry.label:lower() == low or t(entry.label):lower() == low then
      return entry
    end
  end
  return TEXT_STYLE_CATALOG[1]
end

function normalizeTextStyle(modeStr)
  return findTextStyleEntry(modeStr).id
end

function getTextStyleDisplayLabel(modeStr)
  local entry = findTextStyleEntry(modeStr)
  return t(entry.label)
end

function isEmojiSuppressedStyle(modeStr)
  local entry = findTextStyleEntry(modeStr)
  return entry.suppressEmoji == true
end

function getTextStyleInstruction(modeStr)
  local entry = findTextStyleEntry(modeStr)
  if entry.id == "normal" then
    return ""
  end
  if entry.id == "custom" then
    local cp = trim(settings.customStylePrompt or "")
    if cp ~= "" then
      return "Follow this custom writing style instruction: " .. cp .. "\n"
    end
    return ""
  end
  if entry.prompt ~= "" then
    return entry.prompt .. "\n"
  end
  return ""
end

local function recordRecentTextStyle(styleId)
  if styleId == "normal" then return end
  local list = { styleId }
  local raw = tostring(settings.recentTextStyles or "")
  for item in raw:gmatch("[^|]+") do
    local tid = trim(item)
    if tid ~= "" and tid ~= styleId and #list < 5 then
      table.insert(list, tid)
    end
  end
  settings.recentTextStyles = table.concat(list, "|")
  save("recent_text_styles", settings.recentTextStyles)
end

local customStyleDlg = nil
local textStyleDlg = nil

function showCustomStyleEditorDialog(onSaved)
  if customStyleDlg then
    pcall(function() customStyleDlg.dismiss() end)
    customStyleDlg = nil
  end
  local layout = {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    padding = "16dp",
    {
      TextView,
      text = t("Describe how AI should style your text:"),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#E2E8F0",
      textSize = 13,
      padding = "8dp",
    },
    {
      EditText,
      id = "custom_style_prompt_input",
      text = settings.customStylePrompt or "",
      hint = t("e.g., Short energetic WhatsApp status message"),
      layout_width = "fill",
      layout_height = "110dp",
      backgroundColor = "#1E293B",
      textColor = "#FFFFFF",
      hintTextColor = "#94A3B8",
      padding = "10dp",
      gravity = "top",
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_marginTop = "12dp",
      btn(t("Save"), "#16A34A", function()
        vibrate()
        local txt = trim(tostring(custom_style_prompt_input.getText()))
        settings.customStylePrompt = txt
        save("custom_style_prompt", txt)
        if txt ~= "" then
          settings.selectedMode = "custom"
          save("selected_mode", "custom")
        end
        service.speak(t("Custom text style saved"))
        if customStyleDlg then
          pcall(function() customStyleDlg.dismiss() end)
          customStyleDlg = nil
        end
        if onSaved then onSaved() end
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        if customStyleDlg then
          pcall(function() customStyleDlg.dismiss() end)
          customStyleDlg = nil
        end
      end, 1),
    },
  }
  customStyleDlg = dlgCreate(t("Custom Style"), layout)
end

function showTextStyleDialog(onPicked)
  if textStyleDlg then
    pcall(function() textStyleDlg.dismiss() end)
    textStyleDlg = nil
  end
  local activeId = normalizeTextStyle(settings.selectedMode)
  local orderedEntries = {}
  local seen = {}

  local function addEntry(e)
    if e and not seen[e.id] then
      seen[e.id] = true
      table.insert(orderedEntries, e)
    end
  end

  addEntry(findTextStyleEntry(activeId))
  for tid in tostring(settings.recentTextStyles or ""):gmatch("[^|]+") do
    addEntry(findTextStyleEntry(tid))
  end

  local alphaEntries = {}
  for _, entry in ipairs(TEXT_STYLE_CATALOG) do
    if not seen[entry.id] and entry.id ~= "custom" then
      table.insert(alphaEntries, entry)
    end
  end
  table.sort(alphaEntries, function(a, b)
    return t(a.label):lower() < t(b.label):lower()
  end)
  for _, entry in ipairs(alphaEntries) do
    addEntry(entry)
  end
  addEntry(findTextStyleEntry("custom"))

  local function buildDisplayRow(entry)
    local lbl = t(entry.label)
    if entry.id == activeId then
      return lbl .. " (" .. t("Selected") .. ")"
    end
    return lbl
  end

  local displayLabels = {}
  for _, entry in ipairs(orderedEntries) do
    table.insert(displayLabels, buildDisplayRow(entry))
  end

  textStyleDlg = dlgCreate(t("Select Text Style"), {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "fill",
    padding = "12dp",
    {
      TextView,
      id = "current_style_header",
      text = t("Current Style:") .. " " .. getTextStyleDisplayLabel(activeId),
      layout_width = "fill",
      layout_height = "wrap_content",
      textSize = 14,
      padding = "8dp",
    },
    {
      EditText,
      id = "style_search_box",
      hint = t("Search styles..."),
      layout_width = "fill",
      layout_height = "wrap_content",
      textSize = 13,
      singleLine = true,
      padding = "10dp",
    },
    {
      ListView,
      id = "style_listview",
      layout_width = "fill",
      layout_height = "0dp",
      layout_weight = 1,
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      btn(t("Custom Style Prompt"), "#7C3AED", function()
        vibrate()
        showCustomStyleEditorDialog(function()
          if textStyleDlg then
            pcall(function() textStyleDlg.dismiss() end)
            textStyleDlg = nil
          end
          if onPicked then onPicked(getTextStyleDisplayLabel(settings.selectedMode)) end
        end)
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        if textStyleDlg then
          pcall(function() textStyleDlg.dismiss() end)
          textStyleDlg = nil
        end
      end, 1),
    },
  })

  local visibleEntries = orderedEntries
  style_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, displayLabels))
  style_search_box.addTextChangedListener({
    onTextChanged = function(seqText)
      local q = trim(tostring(seqText or "")):lower()
      local filteredEntries = {}
      local filteredLabels = {}
      for _, entry in ipairs(orderedEntries) do
        local lbl = t(entry.label)
        if q == "" or lbl:lower():find(q, 1, true) or entry.id:lower():find(q, 1, true) then
          table.insert(filteredEntries, entry)
          table.insert(filteredLabels, buildDisplayRow(entry))
        end
      end
      visibleEntries = filteredEntries
      style_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, filteredLabels))
    end,
  })
  style_listview.setOnItemClickListener({
    onItemClick = function(_, _, position, _)
      local chosen = visibleEntries[position + 1]
      if chosen then
        vibrate()
        settings.selectedMode = chosen.id
        save("selected_mode", chosen.id)
        recordRecentTextStyle(chosen.id)
        local chosenLabel = t(chosen.label)
        service.speak(t("Text style set to") .. " " .. chosenLabel)
        if textStyleDlg then
          pcall(function() textStyleDlg.dismiss() end)
          textStyleDlg = nil
        end
        if chosen.id == "custom" and trim(settings.customStylePrompt or "") == "" then
          showCustomStyleEditorDialog(function()
            if onPicked then onPicked(getTextStyleDisplayLabel(settings.selectedMode)) end
          end)
        elseif onPicked then
          onPicked(chosenLabel)
        end
      end
    end,
  })
end

function showAISettingsDialog()
  local modelList = getAIModelOptions()
  settings.selectedMode = normalizeTextStyle(settings.selectedMode)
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
      {
        TextView,
        id = "api_provider_credit_text",
        text = t("Default AI Provider:") .. " " .. DEFAULT_PROVIDER_NAME,
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        backgroundColor = "#1E293B",
        textSize = 13,
        padding = "10dp",
      },
      makeSwitchItem("use_custom_api_switch", "Use Custom API (Off = Quick Dictate Pro, On = Custom)", settings.useCustomAPI),
      {
        TextView,
        id = "model_text",
        text = t("Selected AI model:"),
        layout_width = "wrap_content",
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
        text = t("Refresh Models"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#0284C7",
        textColor = "#FFFFFF",
        padding = "10dp",
        allCaps = false,
        onClick = function()
          vibrate()
          service.speak("Checking Quick Dictate Pro status...")
          refreshDefaultAIModels(function(ok, updatedModels, providerName, healthyCount, totalCount)
            modelList = updatedModels
            pcall(function()
              if model_spinner then
                model_spinner.adapter = ArrayAdapter(service, android.R.layout.simple_spinner_item, modelList)
                for i, m in ipairs(modelList) do
                  if m == settings.selectedModel then
                    model_spinner.setSelection(i - 1)
                    break
                  end
                end
              end
              if api_provider_credit_text then
                api_provider_credit_text.setText(t("Default AI Provider:") .. " " .. tostring(providerName) .. " (" .. tostring(healthyCount or 0) .. "/" .. tostring(totalCount or 0) .. " online)")
              end
            end)
            if ok then
              service.speak(tostring(providerName) .. " ready (" .. tostring(healthyCount) .. " endpoints online)")
            else
              service.speak(tostring(providerName) .. " check failed")
            end
          end)
        end,
      },
      {
        Button,
        id = "configure_custom_api_button",
        text = t("Configure Custom API"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#7C3AED",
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
      makeSwitchItem("apply_style_in_chat_switch", "Apply selected text style in Chat with AI", settings.applyStyleInChat == true, settings.useAIMode),
      makeSwitchItem("provide_context_switch", "Provide context for AI always", settings.provideContextForAI, settings.useAIMode),
      makeSwitchItem("add_emoji_switch", "Add Emojis to the result text", settings.addEmoji, settings.useAIMode),
      makeSwitchItem("smart_emoji_guard_switch", "Skip forced emojis in Formal, Academic & Objective styles", settings.smartEmojiGuard ~= false, settings.useAIMode and settings.addEmoji),
      makeSwitchItem("selective_emoji_switch", "Suggest related emojis from the text before inserting into the text box", settings.selectiveEmojiMode, settings.useAIMode and settings.addEmoji),
      btn(t("Back"), "#475569", function()
        vibrate()
        if tbl2 then tbl2.dismiss() end
      end),
    },
  }
  tbl2 = dlgCreate(t("AI & Model Settings"), layout)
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

  bindSettingSwitch(use_custom_api_switch, "useCustomAPI", "use_custom_api", "Custom API mode has been enabled", "Quick Dictate Pro default mode has been enabled", function(arg)
    updateProviderVis(arg)
  end)
  bindSettingSwitch(use_ai_switch, "useAIMode", "use_ai_mode", "AI mode has been enabled", "AI mode has been disabled", function(arg)
    add_emoji_switch.setEnabled(arg)
    provide_context_switch.setEnabled(arg)
    if apply_style_in_chat_switch then
      apply_style_in_chat_switch.setEnabled(arg)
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
end

function showFeedbackUISettingsDialog()
  local langList = {}
  for k, _ in pairs(uiLanguages) do
    table.insert(langList, k)
  end
  table.sort(langList, function(a, b)
    return string.lower(a) < string.lower(b)
  end)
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
        if tbl2 then tbl2.dismiss() end
      end),
    },
  }
  tbl2 = dlgCreate(t("Feedback, Sound & UI Settings"), layout)
  bindSettingSwitch(announce_tts_switch, "announceTTS", "announce_tts", "TTS announcement has been enabled", "TTS announcement has been disabled")
  bindSettingSwitch(vibrate_on_start_end_switch, "vibrateOnStartEnd", "vibrate_on_start_end", "Vibration on start and end has been enabled", "Vibration on start and end has been disabled")
  bindSettingSwitch(play_sound_switch, "playSound", "play_sound", "Sound feedback has been enabled", "Sound feedback has been disabled")
  bindSettingSwitch(play_settings_sound_switch, "playSettingsSound", "play_settings_sound", "Settings opening sound has been enabled", "Settings opening sound has been disabled")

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
          pcall(function() if tbl2 then tbl2.dismiss() end end)
          pcall(function() if tbl then tbl.dismiss() end end)
          showSettings()
          showFeedbackUISettingsDialog()
        end)
      end
    end,
  })
end

local PLUGIN_VERSION_CODE = 4
local PLUGIN_VERSION_NAME = "1.3"
local UPDATE_MANIFEST_URL = "https://raw.githubusercontent.com/sandeepghimeere46-code/quick-ai-dictation-server/main/update.json"
local updateDlg = nil

function formatWhatsNewMultiline(rawVal)
  local lines = {}
  if type(rawVal) == "table" then
    for _, item in ipairs(rawVal) do
      local cleaned = stripMarkdownSymbols(tostring(item or ""))
      if cleaned ~= "" then
        table.insert(lines, cleaned)
      end
    end
  elseif type(rawVal) == "string" then
    local normalized = tostring(rawVal):gsub("\r\n", "\n"):gsub("\r", "\n")
    for line in normalized:gmatch("[^\n]+") do
      local cleaned = stripMarkdownSymbols(line)
      if cleaned ~= "" then
        table.insert(lines, cleaned)
      end
    end
  end
  if #lines == 0 then
    return t("No changelog notes provided.")
  end
  return table.concat(lines, "\n")
end

function getLocalVersionCode()
  local saved = tonumber(tbl3.getString("installed_version_code", tostring(PLUGIN_VERSION_CODE))) or PLUGIN_VERSION_CODE
  if PLUGIN_VERSION_CODE > saved then
    return PLUGIN_VERSION_CODE
  end
  return saved
end

function fetchUpdateManifest(onDone)
  local url = UPDATE_MANIFEST_URL .. "?t=" .. tostring(os.time())
  Http.get(url, function(code, body)
    if code == 200 and body and trim(body) ~= "" then
      local ok, dec = pcall(cjson.decode, body)
      if ok and type(dec) == "table" and tonumber(dec.version_code) then
        onDone(true, dec, nil)
        return
      end
      onDone(false, nil, "Invalid update manifest")
      return
    end
    onDone(false, nil, "HTTP " .. tostring(code))
  end)
end

function applyOneTapUpdate(manifest, onProgress, onDone)
  if type(manifest) ~= "table" or type(manifest.files) ~= "table" or #manifest.files == 0 then
    if onDone then onDone(false, "No update files listed in manifest") end
    return
  end
  local staged = {}
  local total = #manifest.files

  local function writeFileSafe(pathStr, content)
    local parent = pathStr:match("^(.*)/[^/]+$")
    if parent and parent ~= "" then
      ensureDirExists(parent)
    end
    local f = io.open(pathStr, "wb")
    if not f then
      return false
    end
    f:write(content)
    f:close()
    return true
  end

  local function fetchIdx(idx)
    if idx > total then
      for _, item in ipairs(staged) do
        local okWrite = writeFileSafe(v36 .. item.path, item.data)
        if not okWrite then
          if onDone then onDone(false, "Failed saving " .. tostring(item.path)) end
          return
        end
        if text4 and text4 ~= "" and text4 ~= v36 then
          pcall(writeFileSafe, text4 .. item.path, item.data)
        end
      end
      local newCode = tostring(tonumber(manifest.version_code) or PLUGIN_VERSION_CODE)
      local newVer = tostring(manifest.version or PLUGIN_VERSION_NAME)
      save("installed_version_code", newCode)
      save("installed_version_name", newVer)
      if onDone then onDone(true, "Updated to v" .. newVer) end
      return
    end

    local entry = manifest.files[idx]
    local relPath = trim(entry.path or "")
    local fileUrl = trim(entry.url or "")
    if relPath == "" or fileUrl == "" then
      if onDone then onDone(false, "Invalid file entry at index " .. idx) end
      return
    end
    if onProgress then
      onProgress(idx, total, relPath)
    end
    local sep = fileUrl:find("?") and "&" or "?"
    Http.get(fileUrl .. sep .. "t=" .. tostring(os.time()), function(code, body)
      if code ~= 200 or not body or #body < (tonumber(entry.min_bytes) or 1) then
        if onDone then onDone(false, "Download failed for " .. relPath .. " (HTTP " .. tostring(code) .. ")") end
        return
      end
      if relPath:match("%.lua$") then
        local head = body:sub(1, 40)
        if head:find("^%s*<!?[dD][oO][cC][tT][yY][pP][eE]") or head:find("^%s*<[hH][tT][mM][lL]") or head:find("^404:") then
          if onDone then onDone(false, "Invalid Lua download for " .. relPath) end
          return
        end
      end
      table.insert(staged, { path = relPath, data = body })
      fetchIdx(idx + 1)
    end)
  end

  fetchIdx(1)
end

function showUpdateAndWhatsNewDialog(prefetchedManifest)
  if updateDlg then
    pcall(function() updateDlg.dismiss() end)
    updateDlg = nil
  end
  local activeManifest = prefetchedManifest
  local localVer = tbl3.getString("installed_version_name", PLUGIN_VERSION_NAME)
  local localCode = getLocalVersionCode()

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
        id = "updater_status_text",
        text = t("Checking for updates..."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        backgroundColor = "#1E293B",
        textSize = 14,
        padding = "12dp",
      },
      {
        TextView,
        text = t("What's New"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#FBBF24",
        textSize = 14,
        padding = "8dp",
      },
      {
        TextView,
        id = "updater_whats_new_text",
        text = t("Loading changelog..."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        textSize = "14sp",
        padding = "12dp",
        singleLine = false,
        maxLines = 60,
      },
      {
        Button,
        id = "updater_install_btn",
        text = t("Update Now"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#16A34A",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        visibility = View.GONE,
        onClick = function()
          if not activeManifest then return end
          vibrate()
          service.speak(t("Downloading and installing update..."))
          pcall(function()
            if updater_install_btn then updater_install_btn.setEnabled(false) end
            if updater_status_text then updater_status_text.setText(t("Starting one-tap update...")) end
          end)
          applyOneTapUpdate(activeManifest, function(doneIdx, totalFiles, relName)
            pcall(function()
              if updater_status_text then
                updater_status_text.setText(t("Updating file") .. " " .. tostring(doneIdx) .. "/" .. tostring(totalFiles) .. ": " .. tostring(relName))
              end
            end)
          end, function(ok, msg)
            pcall(function()
              if updater_status_text then
                if ok then
                  updater_status_text.setText(t("Update installed successfully! Tap Restart Plugin to load the new version.") .. " (v" .. tostring(activeManifest.version or PLUGIN_VERSION_NAME) .. ")")
                else
                  updater_status_text.setText(t("Update failed") .. ": " .. tostring(msg))
                end
              end
              if updater_install_btn then
                if ok then
                  updater_install_btn.setVisibility(View.GONE)
                else
                  updater_install_btn.setEnabled(true)
                end
              end
              if updater_restart_btn then
                updater_restart_btn.setVisibility(ok and View.VISIBLE or View.GONE)
              end
              if ok and update_available_banner then
                update_available_banner.setVisibility(View.GONE)
              end
            end)
            if ok then
              service.speak(t("Update installed successfully! Tap Restart Plugin to load the new version."))
            else
              service.speak(t("Update failed") .. ": " .. tostring(msg))
            end
          end)
        end,
      },
      {
        Button,
        id = "updater_restart_btn",
        text = t("Restart Plugin"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#2563EB",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        visibility = View.GONE,
        onClick = function()
          vibrate()
          service.speak(t("Restarting Quick AI Dictation..."))
          dismissOpenDialogs()
          task(180, function()
            _G.__QAD_RESTART_TO_SETTINGS = true
            translationStrings = nil
            local okReload = pcall(dofile, v36 .. "main.lua")
            if not okReload then
              _G.__QAD_RESTART_TO_SETTINGS = nil
              service.speak(t("Please reopen Quick AI Dictation to finish updating."))
            end
          end)
        end,
      },
      btn(t("Check Again"), "#0284C7", function()
        vibrate()
        pcall(function()
          if updater_status_text then updater_status_text.setText(t("Checking for updates...")) end
          if updater_install_btn then updater_install_btn.setVisibility(View.GONE) end
        end)
        service.speak(t("Checking for updates..."))
        fetchUpdateManifest(function(ok, dec, err)
          pcall(function()
            if ok and dec then
              activeManifest = dec
              local rCode = tonumber(dec.version_code) or 0
              local rVer = tostring(dec.version or rCode)
              local notes = formatWhatsNewMultiline(dec.whats_new)
              if updater_whats_new_text then updater_whats_new_text.setText(notes) end
              if rCode > getLocalVersionCode() then
                if updater_status_text then
                  updater_status_text.setText(t("Update available") .. ": v" .. rVer .. " (" .. t("Installed") .. ": v" .. localVer .. ")")
                end
                if updater_install_btn then
                  updater_install_btn.setText(t("Update Now") .. " (v" .. rVer .. ")")
                  updater_install_btn.setVisibility(View.VISIBLE)
                end
                service.speak(t("Update available") .. " v" .. rVer)
              else
                if updater_status_text then
                  updater_status_text.setText(t("You are on the latest version") .. " (v" .. localVer .. ")")
                end
                if updater_install_btn then updater_install_btn.setVisibility(View.GONE) end
                service.speak(t("You are already on the latest version."))
              end
            else
              if updater_status_text then updater_status_text.setText(t("Update check failed") .. ": " .. tostring(err)) end
              service.speak(t("Failed to check for updates"))
            end
          end)
        end)
      end),
      makeSwitchItem("auto_check_updates_switch", "Auto-check for updates on startup", settings.autoCheckUpdates),
      btn(t("Back"), "#475569", function()
        vibrate()
        if updateDlg then
          pcall(function() updateDlg.dismiss() end)
          updateDlg = nil
        end
      end),
    },
  }
  updateDlg = dlgCreate(t("Updates & What's New"), layout)
  bindSettingSwitch(auto_check_updates_switch, "autoCheckUpdates", "auto_check_updates", "Automatic update check has been enabled", "Automatic update check has been disabled")

  local function renderManifest(dec)
    local rCode = tonumber(dec.version_code) or 0
    local rVer = tostring(dec.version or rCode)
    local notes = formatWhatsNewMultiline(dec.whats_new)
    pcall(function()
      if updater_whats_new_text then updater_whats_new_text.setText(notes) end
      if rCode > localCode then
        if updater_status_text then
          updater_status_text.setText(t("Update available") .. ": v" .. rVer .. " (" .. t("Installed") .. ": v" .. localVer .. ")")
        end
        if updater_install_btn then
          updater_install_btn.setText(t("Update Now") .. " (v" .. rVer .. ")")
          updater_install_btn.setVisibility(View.VISIBLE)
        end
      else
        if updater_status_text then
          updater_status_text.setText(t("You are on the latest version") .. " (v" .. localVer .. ")")
        end
        if updater_install_btn then updater_install_btn.setVisibility(View.GONE) end
      end
    end)
  end

  if activeManifest then
    renderManifest(activeManifest)
  else
    fetchUpdateManifest(function(ok, dec, err)
      if ok and dec then
        activeManifest = dec
        renderManifest(dec)
      else
        pcall(function()
          if updater_status_text then updater_status_text.setText(t("Update check failed") .. ": " .. tostring(err)) end
          if updater_whats_new_text then updater_whats_new_text.setText(t("Could not load What's New.")) end
        end)
      end
    end)
  end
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
      btn(t("Word Dictionary"), "#795548", function()
        vibrate()
        showWordDictionaryDialog()
      end),
      btn(t("Backup and Restore"), "#475569", function()
        vibrate()
        showBackupRestoreDialog()
      end),
      btn(t("Updates & What's New"), "#0284C7", function()
        vibrate()
        showUpdateAndWhatsNewDialog()
      end),
      btn(t("Back"), "#475569", function()
        vibrate()
        if tbl2 then tbl2.dismiss() end
      end),
    },
  }
  tbl2 = dlgCreate(t("Tools, Dictionary & Backup"), layout)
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
    { label = t("General Settings"), keys = "general dictation continuous actions menu clipboard space new line append opening", open = function() showGeneralSettingsDialog() end },
    { label = t("Continuous voice dictation") .. " -> " .. t("General Settings"), keys = "continuous voice dictation auto listen hands free", open = function() showGeneralSettingsDialog() end },
    { label = t("Show actions menu instead of starting dictation") .. " -> " .. t("General Settings"), keys = "actions menu custom mode start dictation", open = function() showGeneralSettingsDialog() end },
    { label = t("What do you want to add in the last of the text") .. " -> " .. t("General Settings"), keys = "append end nothing space new line newline", open = function() showGeneralSettingsDialog() end },
    { label = t("Copy result text to clipboard") .. " -> " .. t("General Settings"), keys = "copy clipboard auto unavailable textbox", open = function() showGeneralSettingsDialog() end },
    { label = t("Customize Action Menu") .. " -> " .. t("General Settings"), keys = "customize action menu reorder hide show toggle rename dictation enhance chat settings", open = function() showCustomizeActionMenuDialog() end },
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
    { label = t("Custom Style") .. " -> " .. t("AI & Model Settings"), keys = "custom text style prompt", open = function() showCustomStyleEditorDialog() end },
    { label = t("Provide context for AI always") .. " -> " .. t("AI & Model Settings"), keys = "provide context ai prompt always", open = function() showAISettingsDialog() end },
    { label = t("Add Emojis to the result text") .. " -> " .. t("AI & Model Settings"), keys = "emoji suggest selective add emojis", open = function() showAISettingsDialog() end },
    { label = t("Feedback, Sound & UI Settings"), keys = "feedback tts announce speak vibrate sound audio ui language", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Announce the text after inserting into the text box") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "tts announce speak insert", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Vibrate on Start and End") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "vibrate vibration start end haptic", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Play sound at the beginning and end of dictation") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "sound play audio dictation settings", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Select user interface language") .. " -> " .. t("Feedback, Sound & UI Settings"), keys = "ui user interface language app language english hindi spanish arabic", open = function() showFeedbackUISettingsDialog() end },
    { label = t("Tools, Dictionary & Backup"), keys = "tools chat dictionary backup restore", open = function() showToolsBackupDialog() end },
    { label = t("Chat with AI"), keys = "chat ai ask chatgpt conversation", open = function() safeChatDialog() end },
    { label = t("Word Dictionary"), keys = "word dictionary replace add vocabulary", open = function() showWordDictionaryDialog() end },
    { label = t("Backup and Restore"), keys = "backup restore json export import", open = function() showBackupRestoreDialog() end },
    { label = t("Updates & What's New"), keys = "update updater check latest version whats new changelog download auto", open = function() showUpdateAndWhatsNewDialog() end },
    { label = t("Developers"), keys = "developer sandeep ghimeere nepal copyright telegram whatsapp email contact channel", open = function() showDevelopersDialog() end },
    { label = t("Reset Settings"), keys = "reset clear default factory settings", open = function() showConfirmationDialog() end },
  }

  local searchSlotWidgets = {}
  for i = 1, 10 do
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
        textSize = "14sp",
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
          if tbl then tbl.dismiss() end
        end, 1),
      },
    },
  }
  tbl = dlgCreate("Quick AI Dictation", menuLayout)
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
        for _, entry in ipairs(searchEntries) do
          local hay = (tostring(entry.label) .. " " .. tostring(entry.keys)):lower()
          if string.find(hay, q, 1, true) then
            table.insert(matches, entry)
            if #matches >= 10 then break end
          end
        end
        pcall(function()
          if settings_search_clear_btn then settings_search_clear_btn.setVisibility(View.VISIBLE) end
          if settings_categories_box then settings_categories_box.setVisibility(View.GONE) end
          if settings_search_results_box then settings_search_results_box.setVisibility(View.VISIBLE) end
          for i = 1, 10 do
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
  v6 = dlgCreate(t("Configuration of Opening Settings"), {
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
          onClick = function()
            vibrate()
          end,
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
          onClick = function()
            vibrate()
          end,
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
          onClick = function()
            vibrate()
          end,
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
          local v48 = config_radio_group.getCheckedRadioButtonId()
          local text9 = "text_box_not_available"
          local v49 = text_box_not_available.getId()
          if v48 == v49 then
            text9 = "text_box_not_available"
          else
            v49 = text_box_available_double_tap.getId()
            if v48 == v49 then
              text9 = "text_box_available_double_tap"
            else
              v49 = focus_not_on_text_box.getId()
              if v48 == v49 then
                text9 = "focus_not_on_text_box"
              end
            end
          end
          v49 = settings
          v49.openingConfiguration = text9
          save("opening_configuration", text9)
          service.speak(t("Configuration saved successfully"))
          v6.dismiss()
        end, 1),
        btn(t("Back"), "#475569", function()
          vibrate()
          v6.dismiss()
        end, 1),
      },
    },
  })
  if settings.openingConfiguration == "text_box_not_available" then
    text_box_not_available.setChecked(true)
  else
    if settings.openingConfiguration == "text_box_available_double_tap" then
      text_box_available_double_tap.setChecked(true)
    else
      if settings.openingConfiguration == "focus_not_on_text_box" then
        focus_not_on_text_box.setChecked(true)
      else
        text_box_not_available.setChecked(true)
      end
    end
  end
end

function backupSettings()
  ensureDirExists(text4)
  local v40 = {}
  for v45, v46 in pairs(settings) do
    v40[v45] = v46
  end
  v40.new_line_option = tbl3.getString("new_line_option", "nothing")
  v40.recent_languages = table.concat(recentLanguages, ",")
  v40.word_dictionary = v37
  v40.custom_action_menu_json = tbl3.getString("custom_action_menu_json", "")
  local payloadJson = cjson.encode(v40)
  local v41 = text4 .. "Quick AI Dictation Backup.json"
  local text6 = io.open(v41, "w")
  if not text6 and v36 and v36 ~= "" then
    ensureDirExists(v36)
    text6 = io.open(v36 .. "Quick AI Dictation Backup.json", "w")
  end
  if text6 then
    text6:write(payloadJson)
    text6:close()
    return true
  end
  return false
end

function restoreSettings()
  local text7
  local v42 = io.open(text4 .. "Quick AI Dictation Backup.json", "r")
  if not v42 and v36 and v36 ~= "" then
    v42 = io.open(v36 .. "Quick AI Dictation Backup.json", "r")
  end
  if not v42 then
    return false, "Backup file not found"
  end
  local v43 = v42:read("*all")
  v42:close()
  local v44 = v43
  text6, text7 = pcall(cjson.decode, v44)
  if not text6 then
    return false, "Invalid backup file format"
  end
  v44 = settings
  local text8 = text7.selectedLanguage
  if not text8 then
    text8 = text7.selected_language
    if not text8 then
      text8 = "English (United States)"
    end
  end
  v44.selectedLanguage = text8
  v44 = settings
  text8 = text7.selectedTargetLanguage
  if not text8 then
    text8 = text7.selected_target_language
    if not text8 then
      text8 = "English (United States)"
    end
  end
  v44.selectedTargetLanguage = text8
  v44 = settings
  text8 = text7.selectedModel
  if not text8 then
    text8 = text7.selected_model
    if not text8 then
      text8 = DEFAULT_PROVIDER_NAME
    end
  end
  v44.selectedModel = normalizeDefaultAIModel(text8)
  v44 = settings
  text8 = text7.selectedMode
  if not text8 then
    text8 = text7.selected_mode
    if not text8 then
      text8 = "normal"
    end
  end
  v44.selectedMode = text8
  v44 = settings
  v44.customBaseUrl = text7.customBaseUrl or text7.custom_base_url or ""
  v44.customApiKey = text7.customApiKey or text7.custom_api_key or text7.customGeminiAPI or text7.custom_gemini_api or ""
  v44.customModel = text7.customModel or text7.custom_model or "gpt-4o-mini"
  v44.customFallbackBaseUrl = text7.customFallbackBaseUrl or text7.custom_fallback_base_url or ""
  v44.customFallbackApiKey = text7.customFallbackApiKey or text7.custom_fallback_api_key or ""
  v44.customFallbackModel = text7.customFallbackModel or text7.custom_fallback_model or "gpt-4o-mini"
  if text7.fallbackToDefaultAI ~= nil then
    v44.fallbackToDefaultAI = (text7.fallbackToDefaultAI ~= false)
  elseif text7.fallback_to_default_ai ~= nil then
    v44.fallbackToDefaultAI = (text7.fallback_to_default_ai ~= false)
  else
    v44.fallbackToDefaultAI = true
  end
  v44 = settings
  text8 = text7.currentUILang
  if not text8 then
    text8 = text7.selected_ui_language
    if not text8 then
      text8 = "English"
    end
  end
  v44.currentUILang = text8
  v44 = text7.autoCopyWhenTextBoxUnavailable
  if v44 ~= nil then
    v44 = settings
    v44.autoCopyWhenTextBoxUnavailable = text7.autoCopyWhenTextBoxUnavailable
  else
    v44 = text7.auto_copy_when_textbox_unavailable
    if v44 ~= nil then
      v44 = settings
      v44.autoCopyWhenTextBoxUnavailable = text7.auto_copy_when_textbox_unavailable
    else
      v44 = settings
      v44.autoCopyWhenTextBoxUnavailable = false
    end
  end
  v44 = text7.copyToClipboard
  if v44 ~= nil then
    v44 = settings
    v44.copyToClipboard = text7.copyToClipboard
  else
    v44 = text7.copy_to_clipboard
    if v44 ~= nil then
      v44 = settings
      v44.copyToClipboard = text7.copy_to_clipboard
    else
      v44 = settings
      v44.copyToClipboard = false
    end
  end
  v44 = text7.useAIMode
  if v44 ~= nil then
    v44 = settings
    v44.useAIMode = text7.useAIMode
  else
    v44 = text7.use_ai_mode
    if v44 ~= nil then
      v44 = settings
      v44.useAIMode = text7.use_ai_mode
    else
      v44 = settings
      v44.useAIMode = true
    end
  end
  v44 = text7.addEmoji
  if v44 ~= nil then
    v44 = settings
    v44.addEmoji = text7.addEmoji
  else
    v44 = text7.add_emoji
    if v44 ~= nil then
      v44 = settings
      v44.addEmoji = text7.add_emoji
    else
      v44 = settings
      v44.addEmoji = true
    end
  end
  v44 = text7.selectiveEmojiMode
  if v44 ~= nil then
    v44 = settings
    v44.selectiveEmojiMode = text7.selectiveEmojiMode
  else
    v44 = text7.selective_emoji_mode
    if v44 ~= nil then
      v44 = settings
      v44.selectiveEmojiMode = text7.selective_emoji_mode
    else
      v44 = settings
      v44.selectiveEmojiMode = false
    end
  end
  v44 = text7.playSound
  if v44 ~= nil then
    v44 = settings
    v44.playSound = text7.playSound
  else
    v44 = text7.play_sound
    if v44 ~= nil then
      v44 = settings
      v44.playSound = text7.play_sound
    else
      v44 = settings
      v44.playSound = true
    end
  end
  v44 = text7.vibrateOnStartEnd
  if v44 ~= nil then
    v44 = settings
    v44.vibrateOnStartEnd = text7.vibrateOnStartEnd
  else
    v44 = text7.vibrate_on_start_end
    if v44 ~= nil then
      v44 = settings
      v44.vibrateOnStartEnd = text7.vibrate_on_start_end
    else
      v44 = settings
      v44.vibrateOnStartEnd = true
    end
  end
  v44 = text7.translateText
  if v44 ~= nil then
    v44 = settings
    v44.translateText = text7.translateText
  else
    v44 = text7.translate_text
    if v44 ~= nil then
      v44 = settings
      v44.translateText = text7.translate_text
    else
      v44 = settings
      v44.translateText = false
    end
  end
  v44 = text7.useContinuousVoiceDictation
  if v44 ~= nil then
    v44 = settings
    v44.useContinuousVoiceDictation = text7.useContinuousVoiceDictation
  else
    v44 = text7.use_continuous_voice_dictation
    if v44 ~= nil then
      v44 = settings
      v44.useContinuousVoiceDictation = text7.use_continuous_voice_dictation
    else
      v44 = settings
      v44.useContinuousVoiceDictation = false
    end
  end
  v44 = text7.useCustomMode
  if v44 ~= nil then
    v44 = settings
    v44.useCustomMode = text7.useCustomMode
  else
    v44 = text7.use_custom_mode
    if v44 ~= nil then
      v44 = settings
      v44.useCustomMode = text7.use_custom_mode
    else
      v44 = settings
      v44.useCustomMode = false
    end
  end
  v44 = text7.provideContextForAI
  if v44 ~= nil then
    v44 = settings
    v44.provideContextForAI = text7.provideContextForAI
  else
    v44 = text7.provide_context_for_ai
    if v44 ~= nil then
      v44 = settings
      v44.provideContextForAI = text7.provide_context_for_ai
    else
      v44 = settings
      v44.provideContextForAI = false
    end
  end
  v44 = text7.announceTTS
  if v44 ~= nil then
    v44 = settings
    v44.announceTTS = text7.announceTTS
  else
    v44 = text7.announce_tts
    if v44 ~= nil then
      v44 = settings
      v44.announceTTS = text7.announce_tts
    else
      v44 = settings
      v44.announceTTS = true
    end
  end
  v44 = text7.useCustomAPI
  if v44 ~= nil then
    v44 = settings
    v44.useCustomAPI = text7.useCustomAPI
  else
    v44 = text7.use_custom_api
    if v44 ~= nil then
      v44 = settings
      v44.useCustomAPI = text7.use_custom_api
    else
      v44 = settings
      v44.useCustomAPI = false
    end
  end
  v44 = text7.playSettingsSound
  if v44 ~= nil then
    v44 = settings
    v44.playSettingsSound = text7.playSettingsSound
  else
    v44 = text7.play_settings_sound
    if v44 ~= nil then
      v44 = settings
      v44.playSettingsSound = text7.play_settings_sound
    else
      v44 = settings
      v44.playSettingsSound = true
    end
  end
  if text7.word_dictionary then
    v37 = text7.word_dictionary
    v29()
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
  save("selected_mode", normalizeTextStyle(settings.selectedMode))
  save("custom_style_prompt", text7.customStylePrompt or text7.custom_style_prompt or settings.customStylePrompt or "")
  save("recent_text_styles", text7.recentTextStyles or text7.recent_text_styles or settings.recentTextStyles or "")
  if text7.applyStyleInChat ~= nil then
    save("apply_style_in_chat", text7.applyStyleInChat == true)
  elseif text7.apply_style_in_chat ~= nil then
    save("apply_style_in_chat", text7.apply_style_in_chat == true)
  end
  if text7.smartEmojiGuard ~= nil then
    save("smart_emoji_guard", text7.smartEmojiGuard ~= false)
  elseif text7.smart_emoji_guard ~= nil then
    save("smart_emoji_guard", text7.smart_emoji_guard ~= false)
  end
  save("use_continuous_voice_dictation", settings.useContinuousVoiceDictation)
  save("use_custom_mode", settings.useCustomMode)
  save("provide_context_for_ai", settings.provideContextForAI)
  save("announce_tts", settings.announceTTS)
  save("use_custom_api", settings.useCustomAPI)
  save("custom_base_url", settings.customBaseUrl or "")
  save("custom_api_key", settings.customApiKey or "")
  save("custom_model", settings.customModel or "gpt-4o-mini")
  save("custom_fallback_base_url", settings.customFallbackBaseUrl or "")
  save("custom_fallback_api_key", settings.customFallbackApiKey or "")
  save("custom_fallback_model", settings.customFallbackModel or "gpt-4o-mini")
  save("fallback_to_default_ai", settings.fallbackToDefaultAI ~= false)
  if text7.autoCheckUpdates ~= nil then
    save("auto_check_updates", text7.autoCheckUpdates ~= false)
  elseif text7.auto_check_updates ~= nil then
    save("auto_check_updates", text7.auto_check_updates ~= false)
  end
  save("selected_ui_language", settings.currentUILang)
  save("play_settings_sound", settings.playSettingsSound)
  text8 = "auto_copy_when_textbox_unavailable"
  save("auto_copy_when_textbox_unavailable", settings.autoCopyWhenTextBoxUnavailable)
  if text7.new_line_option then
    save("new_line_option", text7.new_line_option)
  end
  if text7.custom_action_menu_json ~= nil then
    save("custom_action_menu_json", tostring(text7.custom_action_menu_json))
  elseif text7.customActionMenuJson ~= nil then
    save("custom_action_menu_json", tostring(text7.customActionMenuJson))
  end
  if text7.recent_languages then
    save("recent_languages", text7.recent_languages)
    recentLanguages = {}
    for v48 in text7.recent_languages:gmatch("[^,]+") do
      table.insert(recentLanguages, v48)
    end
  end
  reloadAllSettingsFromPreferences()
  v18()
  return true, "Settings restored successfully"
end

function reloadAllSettingsFromPreferences()
  local v40 = settings
  v40.selectedLanguage = tbl3.getString("selected_language", "English (United States)")
  v40 = settings
  v40.selectedTargetLanguage = tbl3.getString("selected_target_language", "English (United States)")
  v40 = settings
  v40.selectedModel = normalizeDefaultAIModel(tbl3.getString("selected_model", DEFAULT_PROVIDER_NAME))
  v40 = settings
  v40.copyToClipboard = tbl3.getBoolean("copy_to_clipboard", false)
  v40 = settings
  v40.useAIMode = tbl3.getBoolean("use_ai_mode", true)
  v40 = settings
  v40.addEmoji = tbl3.getBoolean("add_emoji", true)
  v40 = settings
  v40.selectiveEmojiMode = tbl3.getBoolean("selective_emoji_mode", false)
  v40 = settings
  v40.playSound = tbl3.getBoolean("play_sound", true)
  v40 = settings
  v40.vibrateOnStartEnd = tbl3.getBoolean("vibrate_on_start_end", true)
  v40 = settings
  v40.translateText = tbl3.getBoolean("translate_text", false)
  v40 = settings
  v40.selectedMode = normalizeTextStyle(tbl3.getString("selected_mode", "normal"))
  v40.customStylePrompt = tbl3.getString("custom_style_prompt", "")
  v40.recentTextStyles = tbl3.getString("recent_text_styles", "")
  v40.applyStyleInChat = tbl3.getBoolean("apply_style_in_chat", false)
  v40.smartEmojiGuard = tbl3.getBoolean("smart_emoji_guard", true)
  v40 = settings
  v40.useContinuousVoiceDictation = tbl3.getBoolean("use_continuous_voice_dictation", false)
  v40 = settings
  v40.useCustomMode = tbl3.getBoolean("use_custom_mode", false)
  v40 = settings
  v40.provideContextForAI = tbl3.getBoolean("provide_context_for_ai", false)
  v40 = settings
  v40.announceTTS = tbl3.getBoolean("announce_tts", true)
  v40 = settings
  v40.useCustomAPI = tbl3.getBoolean("use_custom_api", false)
  v40 = settings
  v40.customBaseUrl = tbl3.getString("custom_base_url", "")
  v40.customApiKey = tbl3.getString("custom_api_key", tbl3.getString("custom_gemini_api", ""))
  v40.customModel = tbl3.getString("custom_model", "gpt-4o-mini")
  v40.customFallbackBaseUrl = tbl3.getString("custom_fallback_base_url", "")
  v40.customFallbackApiKey = tbl3.getString("custom_fallback_api_key", "")
  v40.customFallbackModel = tbl3.getString("custom_fallback_model", "gpt-4o-mini")
  v40.fallbackToDefaultAI = tbl3.getBoolean("fallback_to_default_ai", true)
  v40 = settings
  v40.currentUILang = tbl3.getString("selected_ui_language", "English")
  v40 = settings
  v40.playSettingsSound = tbl3.getBoolean("play_settings_sound", true)
  v40 = settings
  v40.autoCopyWhenTextBoxUnavailable = tbl3.getBoolean("auto_copy_when_textbox_unavailable", false)
  v40 = settings
  v40.customActionMenuJson = tbl3.getString("custom_action_menu_json", "")
  v40 = settings
  v40.autoCheckUpdates = tbl3.getBoolean("auto_check_updates", true)
end

function clearAllSettings()
  v27.clear()
  v27.apply()
  save("custom_action_menu_json", "")
  v37 = {}
  recentLanguages = {}
  local v41 = text4 .. "word_dictionary.txt"
  local v40 = io.open(v41, "w")
  if v40 then
    v40:close()
  end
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
    recentTextStyles = "",
    applyStyleInChat = false,
    smartEmojiGuard = true,
    useContinuousVoiceDictation = false,
    useCustomMode = false,
    provideContextForAI = false,
    announceTTS = true,
    useCustomAPI = false,
    customBaseUrl = "",
    customApiKey = "",
    customModel = "gpt-4o-mini",
    customFallbackBaseUrl = "",
    customFallbackApiKey = "",
    customFallbackModel = "gpt-4o-mini",
    fallbackToDefaultAI = true,
    currentUILang = "English",
    playSettingsSound = true,
    autoCopyWhenTextBoxUnavailable = false,
    customActionMenuJson = "",
    autoCheckUpdates = true,
  }
  v18()
end

function showBackupRestoreDialog()
  v10 = dlgCreate(t("Backup and Restore"), {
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
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_marginTop = "20dp",
      btn(t("Backup"), "#4CAF50", function()
        vibrate()
        service.speak(t("Creating backup..."))
        local v46 = backupSettings()
        if v46 then
          service.speak(t("Backup created successfully"))
        else
          service.speak(t("Failed to create backup"))
        end
      end, 1),
      btn(t("Restore"), "#2196F3", function()
        local v46, v47, v48
        vibrate()
        local text9 = "Checking for backup..."
        service.speak(t("Checking for backup..."))
        v46, v47 = restoreSettings()
        if v46 then
          service.speak(t("Settings restored successfully"))
          v10.dismiss()
          if tbl2 then
            tbl2.dismiss()
          end
          if tbl then
            tbl.dismiss()
          end
        else
          service.speak(v47 or t("Backup file not found"))
        end
      end, 1),
    },
    btn(t("Back"), "#475569", function()
      vibrate()
      v10.dismiss()
    end),
  })
end

function showAddWordDialog()
  v11 = dlgCreate(t("Add a New Word"), {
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
        local v46 = trim(tostring(original_word_input.getText()))
        local v47 = trim(tostring(replacement_word_input.getText()))
        if v46 ~= "" and v47 ~= "" then
          v37[v46] = v47
          v29()
          service.speak(t("Word saved successfully"))
          v11.dismiss()
          if v12 then
            v12.dismiss()
          end
          showWordDictionaryDialog()
        else
          service.speak(t("Please enter both original and replacement words"))
        end
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        v11.dismiss()
      end, 1),
    },
  })
end

function showWordDictionaryDialog()
  v28()
  local v41 = {}
  for v49, v50 in pairs(v37) do
    table.insert(v41, v49 .. (" → ") .. v50)
  end
  v12 = dlgCreate(t("Word Dictionary"), {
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
      text = t("Saved Words") .. (" (") .. (#v41) .. ")",
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#FFFFFF",
      textSize = 16,
      padding = "10dp",
      gravity = "center",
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
      btn(t("Clear All Words"), "#FF5722", function()
        vibrate()
        v13 = dlgCreate(t("Confirm Clear"), {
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
              v37 = {}
              v29()
              service.speak(t("All words cleared"))
              v13.dismiss()
              v12.dismiss()
              showWordDictionaryDialog()
            end, 1),
            btn(t("No"), "#4CAF50", function()
              vibrate()
              v13.dismiss()
            end, 1),
          },
        })
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        v12.dismiss()
      end, 1),
    },
  })
  local v43 = #v41
  if 0 < v43 then
    word_list_view.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, v41))
    word_list_view.setOnItemClickListener({
      onItemClick = function(parent, view, position, id2)
        local v53 = v41[position + 1]
        local v54 = v53:match("(.+) →")
        if v54 then
          v14 = dlgCreate(t("Delete Word"), {
            LinearLayout,
            orientation = LinearLayout.VERTICAL,
            layout_width = "fill",
            layout_height = "wrap_content",
            padding = "20dp",
            backgroundColor = "#D32F2F",
            {
              TextView,
              text = t("Do you want to delete this word?") .. ([[

]]) .. v53,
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
                local v58 = v54
                v37[v58] = nil
                v29()
                service.speak(t("Word deleted successfully"))
                v14.dismiss()
                v12.dismiss()
                showWordDictionaryDialog()
              end, 1),
              btn(t("Cancel"), "#4CAF50", function()
                vibrate()
                v14.dismiss()
              end, 1),
            },
          })
        end
      end,
    })
  else
    word_list_view.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, { t("No words saved yet") }))
  end
end

function showConfirmationDialog()
  v4 = dlgCreate(t("Alert:"), {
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
        padding = 10,
      },
      btn(t("Yes"), "#4CAF50", function()
        vibrate()
        clearAllSettings()
        service.speak(t("Settings have been reset."))
        v4.dismiss()
        pcall(function() if tbl2 then tbl2.dismiss() end end)
        pcall(function() if tbl then tbl.dismiss() end end)
      end),
      btn(t("Back"), "#475569", function()
        vibrate()
        v4.dismiss()
      end),
    },
  })
end

function dismissOpenDialogs()
  for _, d in ipairs({ tbl2, tbl, val, actionMenuDlg, updateDlg, textStyleDlg, customStyleDlg, v4, v6, v8, v9, v10, v11 }) do
    pcall(function() if d then d.dismiss() end end)
  end
end

local v30 = nil
function checkOpeningConfiguration()
  local text6, text7, v42
  local v40 = os.time()
  local v41 = settings.openingConfiguration
  if v41 == "text_box_not_available" then
    v41 = service.getEditText()
    if v41 == nil then
      return "settings_no_ticker"
    end
    return "app"
  end
  if settings.openingConfiguration == "focus_not_on_text_box" then
    local okCls, clsName = pcall(function() return node and node.className end)
    if okCls and clsName == "android.widget.EditText" then
      return "app"
    end
    return "settings_no_ticker"
  end
  v41 = settings.openingConfiguration
  if v41 == "text_box_available_double_tap" then
    v41 = service.getEditText()
    if v41 == nil then
      service.speak(t("Text box is not available on the screen."))
      return "no_action"
    end
    text7 = 0
    v42 = v40 - tbl3.getLong("last_tap_time", 0)
    if v42 <= 3 then
      v27.putLong("last_tap_time", 0)
      v27.apply()
      v42 = "settings_immediate"
      do return v42 end
    end
    v27.putLong("last_tap_time", v40)
    v27.apply()
    return "app"
  end
  return "settings"
end

function startApp()
  v28()
  if settings.useCustomMode then
    showOptionsDialog()
  else
    startSpeechRecognition()
  end
end

function safeChatDialog()
  local v40 = type(showChatDialog)
  if v40 == "function" then
    showChatDialog()
  else
    service.speak(t("Chat feature is not available"))
  end
end

local okNet, isNetConnected = pcall(function()
  local connMgr = context.getSystemService(Context.CONNECTIVITY_SERVICE)
  local netInfo = connMgr and connMgr.getActiveNetworkInfo()
  if netInfo ~= nil then
    return netInfo.isConnected() == true
  end
  return true
end)
if okNet and isNetConnected == false and settings.useAIMode then
  settings.useAIMode = false
end
if _G.__QAD_RESTART_TO_SETTINGS then
  _G.__QAD_RESTART_TO_SETTINGS = nil
  v20()
  if settings.playSettingsSound then
    PlaySound("S M.mp3")
  end
  service.postSpeak(200, t("Quick AI Dictation restarted"))
  showSettings()
  return true
end
v20()
v33 = checkOpeningConfiguration()
if v33 == "settings_no_ticker" then
  vibrate()
  if settings.playSettingsSound then
    PlaySound("S M.mp3")
  end
  showSettings()
elseif v33 == "settings_immediate" then
  if v30 then
    v30.stop()
    v30 = nil
  end
  vibrate()
  if settings.playSettingsSound then
    PlaySound("S M.mp3")
  end
  showSettings()
elseif v33 == "settings" then
  if v30 then
    v30.stop()
    vibrate()
    if settings.playSettingsSound then
      PlaySound("S M.mp3")
    end
    showSettings()
    v30 = nil
    return true
  end
  v30 = Ticker()
  v30.Period = 3000
  v30.onTick = function()
    if v30 then
      v30.stop()
      v30 = nil
    end
  end
  v30.start()
  vibrate()
  if settings.playSettingsSound then
    PlaySound("S M.mp3")
  end
  showSettings()
elseif v33 == "app" then
  if v30 then
    v30.stop()
    v30 = nil
    return true
  end
  v30 = Ticker()
  v30.Period = 3000
  v30.onTick = function()
    if v30 then
      v30.stop()
      v30 = nil
    end
  end
  v30.start()
  startApp()
elseif v33 == "no_action" then
  return true
end