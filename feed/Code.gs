/**
 * Agenda Time's calendar feed: a Google Apps Script web app that gives the watch face your events.
 * How to set it up: docs/calendar.md. It runs in your own Google account, reads your calendars and
 * answers only a request that carries your key.
 *
 * Script properties (Project Settings):
 *   KEY        a long random text, letters and digits only; the feed's address ends in ?key=<it>
 *   CALENDARS  optional: calendar ids, separated by commas; without it, your default calendar
 *
 * The answer, read by source/utils/Feed.mc:
 *   {"v": 1, "events": [[start, end, type, importance, "title", "description"], ...]}
 * with the times in minutes since 1970 (UTC).
 */

var TYPE = { MEETING: 0, FOCUS: 1, PERSONAL: 2, SPORT: 3, TRAVEL: 4 };
var IMPORTANCE = { HIGH: 0, NORMAL: 1, LOW: 2 };

/** What the watch keeps: source/utils/Feed.mc's limits. */
var MOST = 24, TITLE = 40, DESCRIPTION = 60;

/**
 * Which type an event is: the first rule whose words are in its title. Change them to your own. An
 * event no rule knows is a focus block if the calendar says so, a meeting if it has guests, and
 * personal otherwise.
 */
var TYPE_RULES = [
  [/\b(run|running|gym|hyrox|swim|ride|yoga|workout|training|match)\b/i, TYPE.SPORT],
  [/\b(train|flight|bus|travel|drive|airport|station)\b/i, TYPE.TRAVEL],
  [/\b(focus|deep work|writing|review)\b/i, TYPE.FOCUS],
  [/\b(meeting|standup|sync|call|interview|1:1)\b/i, TYPE.MEETING]
];

/** A title that starts with this is of high importance; the watch does not show the mark. */
var HIGH_MARK = /^\s*!+\s*/;

/**
 * The event's color in Google Calendar that marks it: Tomato is high, Graphite is low. A calendar shared
 * with the script's account comes without its colors, so there only the title's mark works.
 */
var IMPORTANCE_BY_COLOR = { '11': IMPORTANCE.HIGH, '8': IMPORTANCE.LOW };

function doGet(request) {
  var properties = PropertiesService.getScriptProperties();
  var key = properties.getProperty('KEY');
  if (!key || !request || !request.parameter || request.parameter.key !== key) {
    return json({ error: 'wrong or missing key' });
  }
  var now = new Date();
  // A whole day back, whatever the wearer's time zone: the fixed gauge shows the day from its start.
  var from = new Date(now.getTime() - 24 * 3600 * 1000);
  var to = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 2);
  var ids = (properties.getProperty('CALENDARS') || '').split(',').map(trim).filter(Boolean);
  var calendars = ids.length ? ids.map(function (id) { return CalendarApp.getCalendarById(id); })
    : [CalendarApp.getDefaultCalendar()];
  if (calendars.indexOf(null) >= 0) {
    // Not an empty day: the watch keeps what it has, and says that this is no feed.
    return json({ error: 'no such calendar: ' + ids[calendars.indexOf(null)] });
  }
  var events = [];
  calendars.forEach(function (calendar) {
    calendar.getEvents(from, to).forEach(function (event) { events.push(plain(event, calendar.getId())); });
  });
  return json(feed(events, now));
}

function json(value) {
  return ContentService.createTextOutput(JSON.stringify(value)).setMimeType(ContentService.MimeType.JSON);
}

/**
 * A calendar's event as plain data, for feed(). getMyStatus is the answer of the account that runs the
 * script; of a calendar shared with it, the answer that counts is the calendar's own.
 */
function plain(event, calendarId) {
  var owner = event.getGuestByEmail(calendarId);
  return {
    id: event.getId() + event.getStartTime().getTime(),
    start: event.getStartTime().getTime(),
    end: event.getEndTime().getTime(),
    allDay: event.isAllDayEvent(),
    declined: String(owner ? owner.getGuestStatus() : event.getMyStatus()) === 'NO',
    kind: String(event.getEventType()),
    color: event.getColor(),
    guests: event.getGuestList().length,
    title: event.getTitle(),
    description: event.getDescription() || event.getLocation()
  };
}

/**
 * The answer: without all-day and declined events and working locations, each event once though it is
 * in two calendars, in the order they start. Of more than the watch keeps, those that ended go first,
 * from the earliest, then those farthest ahead.
 */
function feed(events, now) {
  var seen = {};
  var kept = events.filter(function (e) {
    if (e.allDay || e.declined || e.kind === 'WORKING_LOCATION' || e.end <= e.start || seen[e.id]) {
      return false;
    }
    seen[e.id] = true;
    return true;
  }).sort(function (a, b) { return a.start - b.start; });
  var surplus = kept.length - MOST;
  kept = kept.filter(function (e) { return surplus <= 0 || e.end > now.getTime() || surplus-- <= 0; }).slice(0, MOST);
  return {
    v: 1,
    events: kept.map(function (e) {
      return [Math.floor(e.start / 60000), Math.floor(e.end / 60000), typeOf(e), importanceOf(e),
        cut(String(e.title || '').replace(HIGH_MARK, ''), TITLE), cut(plainText(e.description), DESCRIPTION)];
    })
  };
}

function typeOf(e) {
  for (var i = 0; i < TYPE_RULES.length; i++) {
    if (TYPE_RULES[i][0].test(e.title)) {
      return TYPE_RULES[i][1];
    }
  }
  return e.kind === 'FOCUS_TIME' ? TYPE.FOCUS : e.guests > 0 ? TYPE.MEETING : TYPE.PERSONAL;
}

function importanceOf(e) {
  if (HIGH_MARK.test(e.title)) {
    return IMPORTANCE.HIGH;
  }
  var marked = IMPORTANCE_BY_COLOR[e.color];
  return marked === undefined ? IMPORTANCE.NORMAL : marked;
}

/** A description without its markup, which Google Calendar's editor puts there; a title has none. */
function plainText(text) {
  return String(text || '').replace(/<[^>]*>/g, ' ').replace(/&nbsp;/g, ' ').replace(/&lt;/g, '<').replace(/&gt;/g, '>')
    .replace(/&amp;/g, '&');
}

/** The text on one line, cut to a length. */
function cut(text, most) {
  return Array.from(trim(String(text || '').replace(/\s+/g, ' '))).slice(0, most).join('');
}

function trim(text) {
  return text.trim();
}
