# Copy this file to tools/keys.local.ps1 (gitignored) and fill it in.
#
#   Copy-Item tools/keys.example.ps1 tools/keys.local.ps1
#
# Every key is optional. Without them the app still runs end to end on the
# device: sharing opens WhatsApp for a person to press send instead of
# sending by itself.

# Sends caregiver alerts on WhatsApp without anyone pressing send.
$env:TWILIO_ACCOUNT_SID = ""
$env:TWILIO_AUTH_TOKEN = ""
$env:TWILIO_WHATSAPP_FROM = ""   # e.g. +14155238886 (the Twilio sandbox)
