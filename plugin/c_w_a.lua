function decodeResponse(response2)
  if not response2 then
    return response2
  end
  response2 = response2:gsub("\\n", "\n")
  response2 = response2:gsub("\\r", "\r")
  response2 = response2:gsub("\\t", "\t")
  response2 = response2:gsub("\\\"", "\"")
  response2 = response2:gsub("\\'", "'")
  response2 = response2:gsub("\\\\", "\\")
  response2 = response2:gsub("&#10;", "\n")
  response2 = response2:gsub("&#13;", "\r")
  response2 = response2:gsub("&#9;", "\t")
  response2 = response2:gsub("&quot;", "\"")
  response2 = response2:gsub("&apos;", "'")
  response2 = response2:gsub("&lt;", "<")
  response2 = response2:gsub("&gt;", ">")
  response2 = response2:gsub("&amp;", "&")
  return response2
end

function btn(label, bgColor, onClick2, weight)
  local tbl = {}
  tbl.text = label
  tbl.contentDescription = label
  tbl.layout_width = weight and "0dp" or "fill"
  tbl.layout_height = "wrap_content"
  tbl.layout_weight = weight
  tbl.backgroundColor = bgColor
  tbl.textColor = "#FFFFFF"
  tbl.padding = "10dp"
  tbl.allCaps = false
  tbl.onClick = onClick2
  tbl[1] = Button
  return tbl
end

local function getChatHistoryPaths()
  return tostring(dataDir or "") .. "chat_history.json", tostring(pluginDir or "") .. "chat_history.json"
end

function loadChatHistoryFromDisk()
  local primary, fallback = getChatHistoryPaths()
  local f = io.open(primary, "r") or (fallback ~= primary and io.open(fallback, "r"))
  if not f then
    return {}, "", ""
  end
  local raw = f:read("*all") or ""
  f:close()
  if trim(raw) == "" then
    return {}, "", ""
  end
  local ok, dec = pcall(cjson.decode, raw)
  if not ok or type(dec) ~= "table" then
    return {}, "", ""
  end
  local hist = (type(dec.messages) == "table" and dec.messages) or {}
  local lastReply = tostring(dec.lastReply or "")
  local lastUser = tostring(dec.lastUserPrompt or "")
  return hist, lastReply, lastUser
end

function saveChatHistoryToDisk(hist, lastReply, lastUser)
  local primary, fallback = getChatHistoryPaths()
  if type(ensureDirExists) == "function" and dataDir then
    ensureDirExists(dataDir)
  end
  local okEnc, encoded = pcall(cjson.encode, {
    messages = hist or {},
    lastReply = tostring(lastReply or ""),
    lastUserPrompt = tostring(lastUser or ""),
  })
  if not okEnc or not encoded then return false end
  local f = io.open(primary, "w") or (fallback ~= primary and io.open(fallback, "w"))
  if not f then return false end
  f:write(encoded)
  f:close()
  return true
end

chatHistory = {}
lastChatReply = ""
lastChatUserPrompt = ""
isChatGenerating = false
chatLoadedFromDisk = false
chatRequestSeq = 0

function showChatDialog()
  isChatGenerating = false
  chatRequestSeq = chatRequestSeq + 1
  if not chatLoadedFromDisk then
    chatHistory, lastChatReply, lastChatUserPrompt = loadChatHistoryFromDisk()
    chatLoadedFromDisk = true
  end

  local function formatModelHeader(modelLabel)
    local pName = settings.useCustomAPI and "Custom API" or "Quick Dictate Pro"
    local header = pName .. " | " .. tostring(modelLabel)
    if settings.applyStyleInChat and type(getTextStyleDisplayLabel) == "function" then
      header = header .. " | " .. t("Style") .. ": " .. getTextStyleDisplayLabel(settings.selectedMode)
    end
    return header
  end

  local function formatTranscript()
    local parts = {}
    for _, turn in ipairs(chatHistory) do
      if turn.role == "user" then
        table.insert(parts, t("You") .. ": " .. tostring(turn.text or ""))
      else
        table.insert(parts, tostring(turn.model or "AI") .. ": " .. tostring(turn.text or ""))
      end
    end
    return table.concat(parts, "\n\n")
  end

  local function runQuickPrompt(prefixText, emptyFallbackPrompt)
    if isChatGenerating then
      speak(t("Generating Response, Please Wait"))
      return
    end
    local typed = (message_input and trim(tostring(message_input.getText() or ""))) or ""
    if typed ~= "" then
      message_input.setText("")
      sendSuggestedMessage(prefixText .. " " .. typed)
    elseif trim(tostring(lastChatReply or "")) ~= "" then
      sendSuggestedMessage(prefixText .. " " .. tostring(lastChatReply))
    elseif message_input then
      message_input.setText(emptyFallbackPrompt)
      speak(t("Enter or dictate text, then tap Send"))
    end
  end

  local tbl = { layout_width = "fill", layout_height = "fill", backgroundColor = "#0F172A" }
  local tbl2 = {
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "12dp",
    gravity = "top",
  }

  local actionRow1 = {
    id = "action_buttons_layout",
    orientation = LinearLayout.HORIZONTAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    visibility = (#chatHistory > 0 and lastChatReply ~= "") and View.VISIBLE or View.GONE,
  }
  actionRow1[1] = LinearLayout
  actionRow1[2] = btn(t("Insert into Text Box"), "#16A34A", function()
    local latest = trim(tostring(lastChatReply or ""))
    if latest == "" then return end
    local okEd, ed = pcall(function() return service.getEditText() end)
    if okEd and ed then
      local okIns = pcall(function() service.insert(ed, latest) end)
      if okIns then
        speak(t("Text inserted"))
        return
      end
    end
    pcall(function() service.copy(latest) end)
    speak(t("Text copied to clipboard because text box is not available"))
  end, 1)
  actionRow1[3] = btn(t("Copy response to Jieshuo clipboard "), "#2196F3", function()
    local latest = trim(tostring(lastChatReply or ""))
    if latest ~= "" then
      pcall(function() service.copy(latest) end)
      speak(t("Copied response to jieshuo clipboard."))
    end
  end, 1)
  actionRow1[4] = btn(t("Speak Reply"), "#0D9488", function()
    local latest = trim(tostring(lastChatReply or ""))
    if latest == "" then
      speak(t("No reply to speak"))
      return
    end
    if type(toggleConfiguredTTSSpeak) == "function" then
      local state = toggleConfiguredTTSSpeak(latest)
      if state == "stopped" then
        speak(t("Speech stopped"))
      end
    else
      service.speak(latest)
    end
  end, 1)

  local actionRow2 = {
    id = "action_buttons_layout_2",
    orientation = LinearLayout.HORIZONTAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    visibility = (#chatHistory > 0 and lastChatReply ~= "") and View.VISIBLE or View.GONE,
  }
  actionRow2[1] = LinearLayout
  actionRow2[2] = btn(t("Regenerate"), "#7C3AED", function()
    if isChatGenerating then
      speak(t("Generating Response, Please Wait"))
      return
    end
    local prevPrompt = trim(tostring(lastChatUserPrompt or ""))
    if prevPrompt == "" then return end
    if #chatHistory >= 2 and chatHistory[#chatHistory].role == "assistant" and chatHistory[#chatHistory - 1].role == "user" then
      table.remove(chatHistory)
      table.remove(chatHistory)
    end
    sendSuggestedMessage(prevPrompt)
  end, 1)
  actionRow2[3] = btn(t("Share response"), "#FF9800", function()
    local latest = trim(tostring(lastChatReply or ""))
    if latest ~= "" then
      pcall(function()
        if chatDlg then chatDlg.dismiss() end
        if type(dismissOpenDialogs) == "function" then dismissOpenDialogs() end
      end)
      task(200, function()
        local v16 = Intent(Intent.ACTION_SEND)
        v16.setType("text/plain")
        v16.putExtra(Intent.EXTRA_TEXT, latest)
        local chooser = Intent.createChooser(v16, t("Select an app to share response on."))
        chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(chooser)
        speak(t("Select an app to share response on."))
      end)
    end
  end, 1)
  actionRow2[4] = btn(t("Export Chat"), "#0D9488", function()
    if #chatHistory == 0 then
      speak(t("No chat history to export"))
      return
    end
    local targetDir = (tostring(dataDir or "") ~= "" and tostring(dataDir)) or tostring(pluginDir or "")
    if type(ensureDirExists) == "function" and targetDir ~= "" then
      ensureDirExists(targetDir)
    end
    local outPath = targetDir .. "chat_history_export.txt"
    local lines = {
      "Quick AI Dictation - Chat Transcript (" .. os.date("%Y-%m-%d %H:%M") .. ")",
      "============================================================",
      "",
    }
    for idx, turn in ipairs(chatHistory) do
      local who = (turn.role == "user") and t("You") or tostring(turn.model or "AI")
      table.insert(lines, string.format("[%d] %s:\n%s\n", idx, who, tostring(turn.text or "")))
    end
    local f = io.open(outPath, "w")
    if f then
      f:write(table.concat(lines, "\n"))
      f:close()
      pcall(function() service.copy(outPath) end)
      speak(t("Chat exported to Downloads folder"))
    else
      speak(t("Failed to export file"))
    end
  end, 1)
  actionRow2[5] = btn(t("Clear Chat"), "#64748B", function()
    chatRequestSeq = chatRequestSeq + 1
    isChatGenerating = false
    pcall(function()
      if ttsEngine and ttsEngine.isSpeaking and ttsEngine.isSpeaking() then
        ttsEngine.stop()
      end
    end)
    chatHistory = {}
    lastChatReply = ""
    lastChatUserPrompt = ""
    saveChatHistoryToDisk({}, "", "")
    pcall(function()
      if user_message_view then
        user_message_view.setText("")
        user_message_view.setVisibility(View.GONE)
      end
      if response_view then
        response_view.setText("")
        response_view.setVisibility(View.GONE)
      end
      if action_buttons_layout then action_buttons_layout.setVisibility(View.GONE) end
      if action_buttons_layout_2 then action_buttons_layout_2.setVisibility(View.GONE) end
    end)
    speak(t("Chat cleared"))
  end, 1)

  local quickPromptRow = {
    orientation = LinearLayout.HORIZONTAL,
    layout_width = "fill",
    layout_height = "wrap_content",
  }
  quickPromptRow[1] = LinearLayout
  quickPromptRow[2] = btn(t("Summarize"), "#0F766E", function()
    runQuickPrompt("Summarize this clearly and concisely:", "Summarize: ")
  end, 1)
  quickPromptRow[3] = btn(t("Explain Simply"), "#0369A1", function()
    runQuickPrompt("Explain this in very simple words:", "Explain simply: ")
  end, 1)
  quickPromptRow[4] = btn(t("Translate"), "#0284C7", function()
    local tgt = tostring(settings.selectedTargetLanguage or "English")
    runQuickPrompt("Translate this into " .. tgt .. ":", "Translate to " .. tgt .. ": ")
  end, 1)

  local quickPromptRow2 = {
    orientation = LinearLayout.HORIZONTAL,
    layout_width = "fill",
    layout_height = "wrap_content",
  }
  quickPromptRow2[1] = LinearLayout
  quickPromptRow2[2] = btn(t("Fix Grammar"), "#4338CA", function()
    runQuickPrompt("Proofread and fix grammar, spelling, and punctuation only (preserve original meaning and tone):", "Fix Grammar: ")
  end, 1)
  quickPromptRow2[3] = btn(t("Reply Politely"), "#0D9488", function()
    runQuickPrompt("Write a warm, polite, and clear reply to this message:", "Reply Politely: ")
  end, 1)
  quickPromptRow2[4] = btn(t("Turn into Email"), "#7C3AED", function()
    runQuickPrompt("Rewrite this clearly as a well-structured, ready-to-send email:", "Turn into Email: ")
  end, 1)

  local v9 = {
    EditText,
    id = "message_input",
    layout_width = "fill",
    layout_height = "wrap_content",
    hint = t("Enter message..."),
    contentDescription = t("Enter message..."),
    backgroundColor = "#FFFFFF",
    textColor = "#000000",
    padding = "10dp",
  }
  local v10 = {
    orientation = LinearLayout.HORIZONTAL,
    layout_width = "fill",
    layout_height = "wrap_content",
  }
  v10[1] = LinearLayout
  v10[2] = btn(t("Voice input"), "#4CAF50", function()
    if type(startChatVoiceInput) == "function" then
      startChatVoiceInput(function(recognized)
        local txt = (type(trim) == "function" and trim(recognized)) or tostring(recognized or "")
        if txt ~= "" and message_input then
          local prev = tostring(message_input.getText() or "")
          local combined = (prev ~= "" and (prev .. " " .. txt)) or txt
          message_input.setText(combined)
          speak(txt)
        end
      end)
    else
      startSpeechRecognition()
    end
  end, 1)
  v10[3] = btn(t("Send"), "#2196F3", function()
    if isChatGenerating then
      speak(t("Generating Response, Please Wait"))
      return
    end
    local v12 = tostring(message_input.getText())
    if v12 ~= "" then
      sendSuggestedMessage(v12)
      message_input.setText("")
    else
      speak(t("Please enter message first."))
    end
  end, 1)
  v10[4] = btn(t("Back"), "#F44336", function()
    chatRequestSeq = chatRequestSeq + 1
    isChatGenerating = false
    if chatDlg then
      pcall(function() chatDlg.dismiss() end)
    end
  end, 1)

  local currentModelName = (type(getActiveAIModelName) == "function" and getActiveAIModelName()) or (settings.useCustomAPI and settings.customModel) or settings.selectedModel or "Quick Dictate Pro"
  tbl2[1] = LinearLayout
  tbl2[2] = {
    TextView,
    id = "active_model_view",
    layout_width = "fill",
    layout_height = "wrap_content",
    text = formatModelHeader(currentModelName),
    textColor = "#38BDF8",
    padding = "8dp",
  }
  tbl2[3] = {
    TextView,
    id = "user_message_view",
    layout_width = "fill",
    layout_height = "wrap_content",
    text = "",
    textColor = "#93C5FD",
    backgroundColor = "#1E293B",
    padding = "10dp",
    singleLine = false,
    visibility = View.GONE,
  }
  tbl2[4] = {
    TextView,
    id = "response_view",
    layout_width = "fill",
    layout_height = "wrap_content",
    text = formatTranscript(),
    textColor = "#F8FAFC",
    backgroundColor = "#1E293B",
    padding = "12dp",
    singleLine = false,
    visibility = (#chatHistory > 0) and View.VISIBLE or View.GONE,
  }
  tbl2[5] = actionRow1
  tbl2[6] = actionRow2
  tbl2[7] = quickPromptRow
  tbl2[8] = quickPromptRow2
  tbl2[9] = v9
  tbl2[10] = v10
  tbl[1] = ScrollView
  tbl[2] = tbl2

  function sendSuggestedMessage(arg)
    if isChatGenerating then
      speak(t("Generating Response, Please Wait"))
      return
    end
    local userMsg = (type(trim) == "function" and trim(arg)) or tostring(arg or "")
    if userMsg ~= "" then
      if type(isDeviceOffline) == "function" and isDeviceOffline() then
        pcall(function()
          if message_input and ((type(trim) == "function" and trim(tostring(message_input.getText() or "")) == "") or tostring(message_input.getText() or "") == "") then
            message_input.setText(userMsg)
          end
        end)
        speak(t("Speech error: Network error"))
        return
      end
      isChatGenerating = true
      local reqSeq = chatRequestSeq
      lastChatUserPrompt = userMsg
      local configuredModel = (type(getActiveAIModelName) == "function" and getActiveAIModelName()) or (settings.useCustomAPI and settings.customModel) or settings.selectedModel or "Quick Dictate Pro"
      speak(t("Generating Response, Please Wait"))
      pcall(function()
        if active_model_view then
          active_model_view.setText(formatModelHeader(configuredModel))
        end
        if user_message_view then
          user_message_view.setText(t("You") .. ": " .. userMsg)
          user_message_view.setVisibility(View.VISIBLE)
        end
      end)

      local styleHint = ""
      if settings.applyStyleInChat and type(getTextStyleInstruction) == "function" then
        local ins = getTextStyleInstruction(settings.selectedMode)
        if ins and ins ~= "" then
          styleHint = ins
        end
      end

      local historyBlock = ""
      if #chatHistory > 0 then
        local startIdx = math.max(1, #chatHistory - 7)
        local histLines = {}
        for i = startIdx, #chatHistory do
          local item = chatHistory[i]
          local prefix = (item.role == "user") and "User" or "Assistant"
          table.insert(histLines, prefix .. ": " .. tostring(item.text or ""))
        end
        historyBlock = "Conversation history:\n" .. table.concat(histLines, "\n") .. "\n\n"
      end

      local personaRule = (type(getGlobalAIPersonaInstruction) == "function" and getGlobalAIPersonaInstruction()) or ""
      local multilingualRule = (type(getMultilingualPreserveInstruction) == "function" and getMultilingualPreserveInstruction(false)) or ""
      local promptWithRule = styleHint
        .. personaRule
        .. multilingualRule
        .. "Answer clearly in plain text without Markdown symbols like asterisks (*) or backticks (`).\n\n"
        .. historyBlock
        .. "User: " .. userMsg .. "\nAssistant:"

      requestUnifiedAI(promptWithRule, function(replyText, replyingModel)
        if reqSeq ~= chatRequestSeq then return end
        isChatGenerating = false
        local activeReplyModel = (replyingModel and trim(tostring(replyingModel)) ~= "") and trim(tostring(replyingModel)) or configuredModel
        local cleanReply = decodeResponse(replyText) or ""
        if type(stripMarkdownSymbols) == "function" then
          cleanReply = stripMarkdownSymbols(cleanReply)
        end
        if cleanReply == "" then
          cleanReply = t("Unexpected error occurred. Please try again or try with another model.")
        else
          table.insert(chatHistory, { role = "user", text = userMsg })
          table.insert(chatHistory, { role = "assistant", text = cleanReply, model = activeReplyModel })
          while #chatHistory > 16 do
            table.remove(chatHistory, 1)
          end
          lastChatReply = cleanReply
          saveChatHistoryToDisk(chatHistory, lastChatReply, lastChatUserPrompt)
        end
        pcall(function()
          if active_model_view then
            active_model_view.setText(formatModelHeader(activeReplyModel))
          end
          if user_message_view then
            user_message_view.setVisibility(View.GONE)
          end
          if response_view then
            local disp = (#chatHistory > 0 and formatTranscript()) or (tostring(activeReplyModel) .. ": " .. cleanReply)
            response_view.setText(disp)
            response_view.setTextSize(17)
            response_view.setPadding(12, 12, 12, 12)
            response_view.setVisibility(View.VISIBLE)
          end
          if action_buttons_layout then action_buttons_layout.setVisibility(View.VISIBLE) end
          if action_buttons_layout_2 then action_buttons_layout_2.setVisibility(View.VISIBLE) end
        end)
        service.speak(cleanReply)
      end, function(errCode, errReason)
        if reqSeq ~= chatRequestSeq then return end
        isChatGenerating = false
        local detail = (type(trim) == "function" and trim(tostring(errReason or ""))) or tostring(errReason or "")
        local msg = t("Error! Please try again.")
        if detail ~= "" then
          msg = msg .. " (" .. detail .. ")"
        end
        pcall(function()
          if message_input and ((type(trim) == "function" and trim(tostring(message_input.getText() or "")) == "") or tostring(message_input.getText() or "") == "") then
            message_input.setText(userMsg)
          end
          if response_view then
            response_view.setText(tostring(configuredModel) .. " Error: " .. (detail ~= "" and detail or tostring(errCode)))
            response_view.setVisibility(View.VISIBLE)
          end
        end)
        speak(msg)
      end)
    else
      speak(t("Please enter your message first"))
    end
  end

  chatDlg = dlgCreate(t("Chat with AI"), tbl, function()
    chatRequestSeq = chatRequestSeq + 1
    isChatGenerating = false
    if chatDlg then
      pcall(function() chatDlg.dismiss() end)
      chatDlg = nil
    end
  end)
  pcall(function()
    if chatDlg and chatDlg.setOnDismissListener then
      chatDlg.setOnDismissListener({
        onDismiss = function()
          chatRequestSeq = chatRequestSeq + 1
          isChatGenerating = false
        end,
      })
    end
  end)
end
