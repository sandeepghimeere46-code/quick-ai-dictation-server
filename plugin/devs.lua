local function openExternalUrl(urlStr, spokenMsg, isEmail)
  local intentAction = isEmail and Intent.ACTION_SENDTO or Intent.ACTION_VIEW
  local ok = pcall(function()
    local intent = Intent(intentAction, Uri.parse(urlStr))
    if isEmail then
      intent.putExtra(Intent.EXTRA_SUBJECT, "Quick AI Dictation Support")
    end
    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    if service and service.startActivity then
      service.startActivity(intent)
    else
      context.startActivity(intent)
    end
  end)
  if not ok then
    ok = pcall(function()
      local fallbackIntent = Intent(intentAction, Uri.parse(urlStr))
      if isEmail then
        fallbackIntent.putExtra(Intent.EXTRA_SUBJECT, "Quick AI Dictation Support")
      end
      fallbackIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      context.startActivity(fallbackIntent)
    end)
  end
  if ok then
    if spokenMsg then
      pcall(function() service.speak(spokenMsg) end)
    end
    return true
  end
  pcall(function() service.speak(t("Unable to open application")) end)
  return false
end

function showDevelopersDialog()
  if developersdlg then
    pcall(function() developersdlg.dismiss() end)
    developersdlg = nil
  end
  local verLabel = (type(getLocalVersionName) == "function" and getLocalVersionName())
    or tostring(PLUGIN_VERSION_NAME or "2.2")

  local function closeIfOpened(launched)
    if launched and developersdlg then
      pcall(function() developersdlg.dismiss() end)
      developersdlg = nil
    end
  end

  developersdlg = dlgCreate(t("Developer & Contact"), {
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
        LinearLayout,
        orientation = LinearLayout.VERTICAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#1E293B",
        padding = "14dp",
        {
          TextView,
          text = "Quick AI Dictation",
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#38BDF8",
          textSize = 18,
          gravity = "center",
        },
        {
          TextView,
          text = t("Version") .. " " .. tostring(verLabel),
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#94A3B8",
          textSize = 13,
          gravity = "center",
          paddingTop = "4dp",
        },
        {
          TextView,
          text = t("Speak Naturally. Write Effortlessly. Anytime, Anywhere."),
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#E2E8F0",
          textSize = 13,
          gravity = "center",
          paddingTop = "6dp",
        },
      },
      {
        TextView,
        text = t("Developer") .. ": Sandeep Ghimeere\n"
          .. t("Origin") .. ": " .. t("Made in Nepal") .. "\n"
          .. t("Default AI Engine") .. ": Quick Dictate Pro\n"
          .. t("Copyright (c) 2027 Sandeep Ghimeere. All rights reserved."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        textSize = 13,
        padding = "12dp",
        layout_marginTop = "10dp",
      },
      {
        TextView,
        text = t("Community & Channels"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 14,
        paddingTop = "12dp",
        paddingBottom = "4dp",
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        btn(t("Official Telegram Channel"), "#16A34A", function()
          vibrate()
          closeIfOpened(openExternalUrl("https://t.me/jieshuohelperinternational", t("Opening Official Telegram Channel"), false))
        end, 1),
        btn(t("API Telegram Channel"), "#0284C7", function()
          vibrate()
          closeIfOpened(openExternalUrl("https://t.me/AccessibleAPI123", t("Opening API Telegram Channel"), false))
        end, 1),
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "6dp",
        btn(t("YouTube Channel"), "#DC2626", function()
          vibrate()
          closeIfOpened(openExternalUrl("https://youtube.com/@techvision-y4b?si=TCs15GpjOROsuYY8", t("Opening YouTube Channel"), false))
        end, 1),
        btn(t("GitHub"), "#334155", function()
          vibrate()
          closeIfOpened(openExternalUrl("https://github.com/sandeepghimeere46-code", t("Opening GitHub"), false))
        end, 1),
      },
      {
        TextView,
        text = t("Social & Direct Support"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 14,
        paddingTop = "12dp",
        paddingBottom = "4dp",
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        btn(t("Message on Telegram"), "#2563EB", function()
          vibrate()
          closeIfOpened(openExternalUrl("https://t.me/t3b91", t("Opening Telegram contact"), false))
        end, 1),
        btn(t("Chat on WhatsApp"), "#0D9488", function()
          vibrate()
          closeIfOpened(openExternalUrl("https://wa.me/9779707832863", t("Opening WhatsApp chat"), false))
        end, 1),
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "6dp",
        btn(t("Instagram"), "#DB2777", function()
          vibrate()
          closeIfOpened(openExternalUrl("https://www.instagram.com/sandeep2_067?avpt=MTYzczFjN3gzcGJjZg==", t("Opening Instagram"), false))
        end, 1),
        btn(t("Facebook"), "#1D4ED8", function()
          vibrate()
          closeIfOpened(openExternalUrl("https://www.facebook.com/share/1CdUM315LH/", t("Opening Facebook"), false))
        end, 1),
      },
      {
        LinearLayout,
        orientation = LinearLayout.VERTICAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "6dp",
        btn(t("Send an Email"), "#7C3AED", function()
          vibrate()
          closeIfOpened(openExternalUrl("mailto:sandeepghimire7000@gmail.com", t("Opening email client"), true))
        end),
      },
      {
        LinearLayout,
        orientation = LinearLayout.VERTICAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "12dp",
        btn(t("Back"), "#475569", function()
          vibrate()
          if developersdlg then
            pcall(function() developersdlg.dismiss() end)
            developersdlg = nil
          end
        end),
      },
    },
  })
end
