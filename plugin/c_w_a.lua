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

function showChatDialog()
  local tbl = { layout_width = "fill", layout_height = "fill", backgroundColor = "#0F172A" }
  local tbl2 = {
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "12dp",
    gravity = "top",
  }
  local v8 = {
    id = "action_buttons_layout",
    orientation = LinearLayout.HORIZONTAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    visibility = View.GONE,
  }
  v8[1] = LinearLayout
  v8[2] = btn(t("Copy response to Jieshuo clipboard "), "#2196F3", function()
    local v12 = tostring(response_view.getText())
    if v12 ~= "" then
      service.copy(v12)
      speak(t("Copied response to jieshuo clipboard."))
    end
  end, 1)
  v8[3] = btn(t("Share response"), "#FF9800", function()
    local v12 = tostring(response_view.getText())
    if v12 ~= "" then
      pcall(function()
        if chatDlg then
          chatDlg.dismiss()
        end
        if type(dismissOpenDialogs) == "function" then
          dismissOpenDialogs()
        end
      end)
      task(200, function()
        local v16 = Intent(Intent.ACTION_SEND)
        v16.setType("text/plain")
        v16.putExtra(Intent.EXTRA_TEXT, v12)
        local chooser = Intent.createChooser(v16, t("Select an app to share response on."))
        chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(chooser)
        speak(t("Select an app to share response on."))
      end)
    end
  end, 1)
  local v9 = {
    EditText,
    id = "message_input",
    layout_width = "fill",
    layout_height = "wrap_content",
    hint = t("Enter message..."),
    backgroundColor = "#FFFFFF",
    textColor = "#000000",
    padding = "10dp",
  }
  local v10 = {
    orientation = LinearLayout.HORIZONTAL,
    layout_width = "fill",
    layout_height = "wrap_content",
  }
  local val = btn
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
    local v12 = tostring(message_input.getText())
    if v12 ~= "" then
      sendSuggestedMessage(v12)
      message_input.setText("")
    else
      speak(t("Please enter message first."))
    end
  end, 1)
  v10[4] = val(t("Back"), "#F44336", function()
    chatDlg.dismiss()
  end, 1)
  local currentModelName = (type(getActiveAIModelName) == "function" and getActiveAIModelName()) or (settings.useCustomAPI and settings.customModel) or settings.selectedModel or "Quick Dictate Pro"
  local providerLabel = settings.useCustomAPI and "Custom API" or "Quick Dictate Pro"
  tbl2[1] = LinearLayout
  tbl2[2] = {
    TextView,
    id = "active_model_view",
    layout_width = "fill",
    layout_height = "wrap_content",
    text = providerLabel .. " | " .. tostring(currentModelName),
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
    text = "",
    textColor = "#F8FAFC",
    backgroundColor = "#1E293B",
    padding = "12dp",
    singleLine = false,
    visibility = View.GONE,
  }
  tbl2[5] = v8
  tbl2[6] = v9
  tbl2[7] = v10
  tbl[1] = ScrollView
  tbl[2] = tbl2
  function sendSuggestedMessage(arg)
    if arg ~= "" then
      local configuredModel = (type(getActiveAIModelName) == "function" and getActiveAIModelName()) or (settings.useCustomAPI and settings.customModel) or settings.selectedModel or "Quick Dictate Pro"
      speak(t("Generating Response, Please Wait"))
      pcall(function()
        if active_model_view then
          local pName = settings.useCustomAPI and "Custom API" or "Quick Dictate Pro"
          active_model_view.setText(pName .. " | " .. tostring(configuredModel))
        end
        if user_message_view then
          user_message_view.setText("You: " .. arg)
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
      local promptWithRule = styleHint .. "Answer clearly in plain text without Markdown symbols like asterisks (*) or backticks (`).\n\n" .. arg
      requestUnifiedAI(promptWithRule, function(replyText, replyingModel)
        local activeReplyModel = (replyingModel and trim(tostring(replyingModel)) ~= "") and trim(tostring(replyingModel)) or configuredModel
        local cleanReply = decodeResponse(replyText) or ""
        if type(stripMarkdownSymbols) == "function" then
          cleanReply = stripMarkdownSymbols(cleanReply)
        end
        if cleanReply == "" then
          cleanReply = t("Unexpected error occurred. Please try again or try with another model.")
        end
        pcall(function()
          if active_model_view then
            local pName = settings.useCustomAPI and "Custom API" or "Quick Dictate Pro"
            active_model_view.setText(pName .. " | " .. tostring(activeReplyModel))
          end
          if response_view then
            response_view.setText(tostring(activeReplyModel) .. ": " .. cleanReply)
            response_view.setTextSize(18)
            response_view.setPadding(10, 10, 10, 10)
            response_view.setVisibility(View.VISIBLE)
          end
          if action_buttons_layout then
            action_buttons_layout.setVisibility(View.VISIBLE)
          end
        end)
        service.speak(cleanReply)
      end, function(errCode, errReason)
        local detail = (type(trim) == "function" and trim(tostring(errReason or ""))) or tostring(errReason or "")
        local msg = t("Error! Please try again.")
        if detail ~= "" then
          msg = msg .. " (" .. detail .. ")"
        end
        pcall(function()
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

  chatDlg = dlgCreate(t("Chat with AI"), tbl)
end