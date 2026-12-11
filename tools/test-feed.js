// The tests of feed/Code.gs: node tools/test-feed.js (make test-feed). Apps Script runs it in the
// wearer's account; here its functions run on made-up events, with the services it calls faked.
const assert = require('assert');
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const NOW = new Date('2026-12-10T13:20:00Z');
const at = (hm, day = 10) => Date.parse(`2026-12-${day}T${hm}:00Z`);
const event = (o) => ({ id: JSON.stringify(o), start: at('14:30'), end: at('16:00'), allDay: false, declined: false, kind: 'DEFAULT',
  color: '', guests: 0, title: 'Something', description: '', ...o });

const script = { console };
vm.createContext(script);
vm.runInContext(fs.readFileSync(path.join(__dirname, '../feed/Code.gs'), 'utf8'), script);
const feed = (events) => JSON.parse(JSON.stringify(script.feed(events, NOW)));

const tests = {
  'an event is six fields, its times in minutes since 1970'() {
    assert.deepStrictEqual(feed([event({ title: 'Hiring panel', description: 'Round 2', guests: 3, color: '11' })]),
      { v: 1, events: [[at('14:30') / 60000, at('16:00') / 60000, 0, 0, 'Hiring panel', 'Round 2']] });
  },
  'all-day, declined, empty and working-location events are left out, and a copy in another calendar'() {
    const one = event({ id: 'x' });
    assert.strictEqual(feed([event({ allDay: true }), event({ declined: true }), event({ kind: 'WORKING_LOCATION' }),
      event({ end: at('14:30') }), one, { ...one }]).events.length, 1);
  },
  'the type is by the words of the title, then by the calendar'() {
    const type = (o) => feed([event(o)]).events[0][2];
    assert.strictEqual(type({ title: 'Morning run' }), 3);
    assert.strictEqual(type({ title: 'Train home' }), 4);
    assert.strictEqual(type({ title: 'Training plan' }), 3);
    assert.strictEqual(type({ title: 'Block', kind: 'FOCUS_TIME' }), 1);
    assert.strictEqual(type({ title: 'Hiring', guests: 2 }), 0);
    assert.strictEqual(type({ title: 'Dinner' }), 2);
  },
  'the importance is by a mark before the title, which is not shown, then by the color'() {
    const seen = (o) => { const e = feed([event(o)]).events[0]; return [e[3], e[4]]; };
    assert.deepStrictEqual(seen({ title: '! Hiring panel' }), [0, 'Hiring panel']);
    assert.deepStrictEqual(seen({ title: '!Hiring panel', color: '8' }), [0, 'Hiring panel']);
    assert.deepStrictEqual(seen({ title: 'Launch!' }), [1, 'Launch!']);
    assert.deepStrictEqual(seen({ title: 'Lunch', color: '11' }), [0, 'Lunch']);
    assert.deepStrictEqual(seen({ title: 'Lunch', color: '8' }), [2, 'Lunch']);
    assert.deepStrictEqual(seen({ title: null }), [1, '']);
  },
  'texts are one plain line, cut by characters'() {
    const [, , , , title, description] = feed([event({ title: 'é'.repeat(50), description: '<p>Room&nbsp;1</p>\n<b>A &amp; B</b>' })]).events[0];
    assert.strictEqual(title, 'é'.repeat(40));
    assert.strictEqual(description, 'Room 1 A & B');
    assert.strictEqual(feed([event({ title: 'A <-> B if x<5 and y>3' })]).events[0][4], 'A <-> B if x<5 and y>3');
  },
  'of too many events the oldest go first, then the farthest'() {
    const many = [];
    for (let i = 0; i < 10; i++) many.push(event({ id: 'p' + i, start: at('01:00') + i * 60000, end: at('02:00') + i * 60000 }));
    for (let i = 0; i < 20; i++) many.push(event({ id: 'f' + i, start: at('15:00') + i * 60000, end: at('18:00') + i * 60000 }));
    const events = feed(many).events;
    assert.strictEqual(events.length, 24);
    assert.strictEqual(events[0][0], at('01:06') / 60000);
    assert.strictEqual(events[23][0], at('15:19') / 60000);
    assert.strictEqual(feed(many.slice(10).concat(many.slice(10).map((e) => ({ ...e, id: e.id + 'b' })))).events.length, 24);
  },
  'an ended event goes before a coming one even behind an event still in progress'() {
    const long = [event({ id: 'long', start: at('20:00', '09'), end: at('20:00') })];
    for (let i = 0; i < 10; i++) long.push(event({ id: 'p' + i, start: at('01:00') + i * 60000, end: at('02:00') + i * 60000 }));
    for (let i = 0; i < 20; i++) long.push(event({ id: 'f' + i, start: at('15:00') + i * 60000, end: at('18:00') + i * 60000 }));
    const starts = feed(long).events.map((e) => e[0]);
    assert.strictEqual(starts.length, 24);
    assert.strictEqual(starts.filter((s) => s >= at('15:00') / 60000).length, 20);
    assert.strictEqual(starts[0], at('20:00', '09') / 60000);
  },
  "an invitation is declined by the calendar's own answer, not the answer of the account that reads it"() {
    const declined = (mine, owner) => script.plain({ getId: () => 'x', getStartTime: () => NOW, getEndTime: () => NOW,
      isAllDayEvent: () => false, getMyStatus: () => mine, getEventType: () => 'DEFAULT', getColor: () => '', getGuestList: () => [],
      getTitle: () => '', getDescription: () => '', getLocation: () => '',
      getGuestByEmail: (id) => (id === 'me@x' && owner ? { getGuestStatus: () => owner } : null) }, 'me@x').declined;
    assert.strictEqual(declined('YES', 'NO'), true);
    assert.strictEqual(declined('NO', 'YES'), false);
    assert.strictEqual(declined('NO', null), true);
    assert.strictEqual(declined('OWNER', null), false);
  },
  'a calendar that does not exist is an error, not an empty day'() {
    script.PropertiesService = { getScriptProperties: () => ({ getProperty: (n) => ({ KEY: 'k', CALENDARS: 'a@x, typo@x' })[n] }) };
    script.ContentService = { MimeType: { JSON: 'json' }, createTextOutput: (text) => ({ text, setMimeType() { return this; } }) };
    script.CalendarApp = { getCalendarById: (id) => (id === 'a@x' ? { getEvents: () => [] } : null) };
    const answer = JSON.parse(script.doGet({ parameter: { key: 'k' } }).text);
    assert.strictEqual(answer.events, undefined);
    assert.match(answer.error, /typo@x/);
  },
  'a request without the key gets no events'() {
    let reads = 0;
    script.PropertiesService = { getScriptProperties: () => ({ getProperty: (n) => ({ KEY: 'secret' })[n] || null }) };
    script.ContentService = { MimeType: { JSON: 'json' }, createTextOutput: (text) => ({ text, setMimeType() { return this; } }) };
    script.CalendarApp = { getDefaultCalendar: () => ({ getEvents: () => { reads++; return []; } }) };
    for (const request of [undefined, {}, { parameter: {} }, { parameter: { key: 'wrong' } }]) {
      assert.strictEqual(JSON.parse(script.doGet(request).text).events, undefined);
    }
    assert.strictEqual(reads, 0);
    assert.deepStrictEqual(JSON.parse(script.doGet({ parameter: { key: 'secret' } }).text), { v: 1, events: [] });
    script.PropertiesService = { getScriptProperties: () => ({ getProperty: () => null }) };
    assert.strictEqual(JSON.parse(script.doGet({ parameter: {} }).text).events, undefined, 'nor one to a script with no key set');
  },
  "the watch's limits are the script's"() {
    const watch = fs.readFileSync(path.join(__dirname, '../source/utils/Feed.mc'), 'utf8');
    for (const name of ['MOST', 'TITLE', 'DESCRIPTION']) {
      assert.strictEqual(Number(watch.match(new RegExp(`const ${name} = (\\d+);`))[1]), vm.runInContext(name, script), name);
    }
  },
};

let failed = 0;
for (const [name, test] of Object.entries(tests)) {
  try {
    test();
  } catch (error) {
    failed++;
    console.log(`FAIL  ${name}\n${error.message}`);
  }
}
console.log(`${Object.keys(tests).length} tests of the feed, ${failed} failed.`);
process.exit(failed ? 1 : 0);
