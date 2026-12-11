# Your calendar on the watch

A watch face cannot read the phone's calendar. Agenda Time asks a **calendar feed** for your events: a
small script in your own Google account, which reads your calendar and answers the watch. The request
goes through the Garmin Connect app on your phone, and the events are kept on the watch. Agenda Time
has no server and sends them nowhere.

## Set it up

1. Open [script.google.com](https://script.google.com), make a new project, and replace what is in
   `Code.gs` with [`feed/Code.gs`](../feed/Code.gs).
2. In *Project Settings*, add a **script property** `KEY` with a long random text of letters and digits
   only: a password for the feed. To show calendars other than your default one, add `CALENDARS` with
   their ids, separated by commas.
3. *Deploy*, *New deployment*, type *Web app*: **execute as** yourself, **who has access** anyone. The
   watch cannot sign in to Google, so the key is what keeps others out. Google warns that it has not
   verified the app, which is your own script: *Advanced*, *Go to …*, *Allow*.
4. Copy the web app's address, which ends in `/exec`, and add your key: `.../exec?key=YOUR-KEY`. In a
   browser it shows your events as JSON.
5. In the Connect IQ app, open Agenda Time's settings and paste it as **Calendar address**.

Anyone with the whole address can read these events, so keep it to yourself; it is stored with the
face's settings. To shut it, change `KEY`
or delete the deployment.

### If Google blocks the script

An account in Google's [Advanced Protection Program](https://support.google.com/accounts/answer/7539956)
may refuse the script ("Access blocked", `policy_enforced`), and so may a work or school account. Leave
the protection on, and run the script in a second, ordinary Google account that can only read the
calendar:

1. In Google Calendar, signed in to your own account: the calendar's *Settings and sharing*, *Shared
   with*, *Add people and groups*, the second account's address, with *See event details*.
2. Signed in to the second account, click the link in the email this sends. Without that the script
   does not find the calendar.
3. Set the script up as above in the second account, with `CALENDARS` set to your own account's address,
   which is the id of its main calendar.

## What is shown

The events from a day ago to the end of tomorrow, 24 at the most, without all-day and declined ones; of
more, the ones that have ended are left out first. The script decides
each event's type and importance:

- **Type:** by the words of the title (`TYPE_RULES` in the script, to change to your own), then a focus
  block as Focus, an event with guests as Meeting, and the rest as Personal.
- **Importance:** high if the title starts with `!` ("! Hiring panel"; the watch leaves the mark out) or
  you color the event Tomato in Google Calendar, low if you color it Graphite, normal otherwise. A
  calendar shared with a second account comes without its colors, so there only the `!` works.

## When it is updated

The watch asks every 15 minutes, and within five of a change of address, through the phone, so the phone has to be near and online. When it is
not, the face keeps the events it has. *Calendar* in the watch's settings says when the last request
was made and how it ended. A negative error is Connect IQ's:
[what each means](https://developer.garmin.com/connect-iq/api-docs/Toybox/Communications.html).

## Another calendar

Any `https` address that answers this will do:

```json
{"v": 1, "events": [[29520870, 29520960, 0, 0, "Hiring panel", "System design round"]]}
```

Each event is its start and end in minutes since 1970 (UTC), its type (0 meeting, 1 focus, 2 personal,
3 sport, 4 travel), its importance (0 high, 1 normal, 2 low), its title and its description. Keep the
answer to 24 events, with titles of 40 characters and descriptions of 60.
