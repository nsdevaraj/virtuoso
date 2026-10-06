import { CATALOG, Lesson } from "./catalog.ls";

@external("la", "getSpriteByName")
declare function getSpriteByName(ptr: usize, len: i32): u32;
@external("la", "setX")
declare function setX(handle: u32, value: f32): void;
@external("la", "setY")
declare function setY(handle: u32, value: f32): void;
@external("la", "setScale")
declare function setScale(handle: u32, x: f32, y: f32): void;
@external("la", "setAlpha")
declare function setAlpha(handle: u32, value: f32): void;
@external("la", "setVisible")
declare function setVisible(handle: u32, value: i32): void;
@external("la", "setFill")
declare function setFill(handle: u32, rgba: u32): void;
@external("la", "setText")
declare function setText(handle: u32, ptr: usize, len: i32): void;
@external("la", "getText")
declare function getText(handle: u32, ptr: usize, capacity: i32): i32;
@external("la", "keyDown")
declare function keyDown(code: i32): i32;
@external("la", "pointerX")
declare function pointerX(): f32;
@external("la", "pointerY")
declare function pointerY(): f32;
@external("la", "pointerDown")
declare function pointerDown(): i32;
@external("la", "stageWidth")
declare function stageWidth(): f32;
@external("la", "stageHeight")
declare function stageHeight(): f32;
@external("la", "playSoundEx")
declare function playSoundEx(ptr: usize, len: i32, gain: f32, loop: i32, pitch: f32, pan: f32, fade: f32): void;
@external("la", "updateSound")
declare function updateSound(ptr: usize, len: i32, gain: f32, pitch: f32, pan: f32, fade: f32): void;
@external("la", "stopSound")
declare function stopSound(ptr: usize, len: i32): void;
@external("la", "dataSetString")
declare function dataSetString(path: usize, length: i32, value: usize, valueLength: i32): i32;

const FIRST: i32 = 48;
const KEY_COUNT: i32 = 42;
const KEY_X: f32 = 32;
const KEY_Y: f32 = 604;
const KEY_STEP: f32 = 61.44;
const PLAIN_SCALE_X: f32 = 3.5;
const PLAIN_SCALE_Y: f32 = 3.9;
const PLAIN_KEY_Y: f32 = 96;
const PLAIN_CONTENT_WIDTH: f32 = 25 * KEY_STEP * PLAIN_SCALE_X;
const PLAIN_SCROLL_MAX: f32 = PLAIN_CONTENT_WIDTH - 1600;
const PLAIN_THUMB_WIDTH: f32 = 1384 * 1600 / PLAIN_CONTENT_WIDTH;
const PLAIN_THUMB_TRAVEL: f32 = 1384 - PLAIN_THUMB_WIDTH;
const WHITE_PITCHES: i32[] = [0, 2, 4, 5, 7, 9, 11];
const WHITE_POSITIONS: i32[] = [0, 1, 1, 2, 2, 3, 4, 4, 5, 5, 6, 6];
const STAFF_POSITIONS: i32[] = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6];
const KEY_CODES: i32[] = [65, 87, 83, 69, 68, 70, 84, 71, 89, 72, 85, 74, 75, 79, 76, 80, 186];
const SHORTCUTS: string[] = ["A", "W", "S", "E", "D", "F", "T", "G", "Y", "H", "U", "J", "K", "O", "L", "P", ";"];
const NAMES: string[] = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"];
const COLORS: u32[] = [0x76B94DFF, 0x669A42FF, 0x29A780FF, 0x219879FF, 0xEEAC18FF, 0x8963E8FF,
  0x7954CCFF, 0x478FECFF, 0x3F7CCAFF, 0xEB6D91FF, 0xD35D7FFF, 0x677CE0FF];
const LIBRARY_PAGE_SIZE: i32 = 4;
const CATEGORY_NAMES: string[] = ["All lessons", "Exercises", "Folk & favorites", "Classical & ragtime", "Custom import"];
const CUSTOM_IMPORT_LIMIT: i32 = 8192;
const RECORD_LIMIT: i32 = 512;
const RECORD_TAP_FRAMES: i32 = 12;
// Quarter-beat steps; two 4/4 bars caps long pauses in the exported lesson.
const EXPORT_MAX_QUARTERS: i32 = 32;
const EXPORT_PREVIEW_CHARS: i32 = 76;
const RECORDING_TITLE: string = "My recording";
const RECORDING_AUTHOR: string = "Recorded in Swag";

let melody: i32[] = [];
let fingers: i32[] = [];
let lengths: f32[] = [];
let starts: f32[] = [];
let guide: i32[] = [];
let guideFingers: i32[] = [];
let totalBeats: f32 = 0;
let measureBeats: f32 = 1.5;
let lesson: i32 = 0;
let libraryCategory: i32 = 0;
let libraryPage: i32 = 0;
let libraryMatches: i32[] = [];
let customLesson: i32 = -1;
let index: i32 = 0;
let tempo: i32 = 84;
let mode: i32 = 0;
let view: i32 = 0;
let savedMode: i32 = 0;
let scrollOffset: f32 = 0;
let scrollDragging: bool = false;
let viewportWidth: f32 = 1600;
let viewportHeight: f32 = 900;
let portraitLayout: bool = false;
let viewportKnown: bool = false;
let zoomOverride: i32 = -1;
let zoomed: bool = false;
let keyboardScaleX: f32 = 1;
let keyboardScaleY: f32 = 1;
let pianoContentScaleX: f32 = 1;
let keyboardOffsetX: f32 = 0;
let keyboardOffsetY: f32 = 0;
let keyboardParentY: f32 = 0;
let scrollMaximum: f32 = PLAIN_SCROLL_MAX;
let scrollTrackScale: f32 = 1;
let scrollThumbWidth: f32 = PLAIN_THUMB_WIDTH;
let scrollTrackY: f32 = 854;
let scrollTrackX: f32 = 108;
let waterfallTargetY: f32 = 526;
let waterfallScaleY: f32 = 1;
let score: i32 = 0;
let hits: i32 = 0;
let attempts: i32 = 0;
let streak: i32 = 0;
let playing: bool = true;
let completed: bool = false;
let looping: bool = false;
let metronome: bool = false;
let labels: bool = true;
let hands: bool = true;
let sustainPedal: bool = false;
let instructions: bool = false;
let handPanel: bool = false;
let volume: f32 = 0.7;
let instrument: i32 = 0;
let elapsed: f32 = 0;
let visualIndex: f32 = 0;
let currentHit: bool = false;
let demoStarted: bool = false;
let lastBeat: i32 = -1;
let overlay: i32 = 0;
let resumeAfterModal: bool = true;
let pointerNote: i32 = -1;
let suppressClick: i32 = -1;
let spaceHeld: bool = false;
let escapeHeld: bool = false;
let feedbackFrames: i32 = 0;
let flashNote: i32 = -1;
let flashFrames: i32 = 0;
let clock: i32 = 0;
let previousSecond: i32 = -1;
let keyHeld: Int32Array = new Int32Array(KEY_COUNT);
let sustained: Int32Array = new Int32Array(KEY_COUNT);
let touchActive: Int32Array = new Int32Array(32);
let touchIds: Int32Array = new Int32Array(32);
let touchX: Float32Array = new Float32Array(32);
let touchY: Float32Array = new Float32Array(32);
let touchNotes: Int32Array = new Int32Array(32);
let keyTint: Array<u32> = new Array<u32>(KEY_COUNT);
let keyLabel: Array<u32> = new Array<u32>(KEY_COUNT);
let keyFinger: Array<u32> = new Array<u32>(KEY_COUNT);
let keyShortcut: Array<u32> = new Array<u32>(KEY_COUNT);
let noteRoot: Array<u32> = new Array<u32>(8);
let noteBody: Array<u32> = new Array<u32>(8);
let noteText: Array<u32> = new Array<u32>(8);
let noteHead: Array<u32> = new Array<u32>(8);
let noteSharp: Array<u32> = new Array<u32>(8);
let noteLedger: Array<u32> = new Array<u32>(8);
let shown: Int32Array = new Int32Array(8);
let mini: Array<u32> = new Array<u32>(32);
let importSource: string = "";
let importCursor: i32 = 0;
let importOk: bool = true;
const importBuffer: Uint8Array = new Uint8Array(CUSTOM_IMPORT_LIMIT);
let recording: bool = false;
let replaying: bool = false;
let recordOrigin: i32 = 0;
let recordTempo: i32 = 84;
let recordNotes: i32[] = [];
let recordStarts: i32[] = [];
let recordEnds: i32[] = [];
let replayFrame: i32 = 0;
let replayCursor: i32 = 0;
let replayUntil: Int32Array = new Int32Array(KEY_COUNT);
let replayFades: Int32Array = new Int32Array(KEY_COUNT);
let exportNotes: i32[] = [];
let exportFingers: i32[] = [];
let exportQuarters: i32[] = [];

export function __la_abi_version(): i32 { return 22; }

function node(id: string): u32 {
  const bytes = String.UTF8.encode(id);
  return getSpriteByName(changetype<usize>(bytes), bytes.byteLength);
}

function text(id: string, value: string): void { write(node(id), value); }
function write(handle: u32, value: string): void {
  const bytes = String.UTF8.encode(value);
  setText(handle, changetype<usize>(bytes), bytes.byteLength);
}
function visible(id: string, value: bool): void { setVisible(node(id), value ? 1 : 0); }
function readWidget(id: string): string {
  const length = getText(node(id), importBuffer.dataStart, importBuffer.length);
  return length <= 0 ? "" : String.UTF8.decodeUnsafe(importBuffer.dataStart, length);
}
function black(note: i32): bool {
  const pc = note % 12;
  return pc == 1 || pc == 3 || pc == 6 || pc == 8 || pc == 10;
}
function keyX(note: i32): f32 {
  return KEY_X + <f32>(((note - FIRST) / 12) * 7 + WHITE_POSITIONS[note % 12]) * KEY_STEP
    - (black(note) ? 19 : 0);
}
function noteName(note: i32): string { return NAMES[note % 12] + (note / 12 - 1).toString(); }
function shortcut(note: i32): string { return note >= 60 && note <= 76 ? SHORTCUTS[note - 60] : "click"; }
function multiplier(): i32 { return min(5, 1 + streak / 4); }
function accuracy(): i32 { return attempts == 0 ? 0 : <i32>Math.round(<f64>hits * 100 / <f64>attempts); }
function timeLabel(beats: f32): string {
  const seconds = <i32>(beats * 60 / <f32>tempo);
  return (seconds / 60).toString().padStart(2, "0") + ":" + (seconds % 60).toString().padStart(2, "0");
}
function stopAll(): void {
  const bytes = String.UTF8.encode("");
  stopSound(changetype<usize>(bytes), bytes.byteLength);
  for (let i = 0; i < KEY_COUNT; i++) sustained[i] = 0;
}
function soundId(note: i32): string {
  if (instrument < 3) return (instrument == 0 ? "p" : instrument == 1 ? "o" : "s") + note.toString();
  const hit = note % 12 == 0 ? "k" : note % 12 == 2 ? "s" : "h";
  return (instrument == 3 ? "d" : "e") + hit;
}
function sound(note: i32): void {
  const bytes = String.UTF8.encode(soundId(note));
  stopSound(changetype<usize>(bytes), bytes.byteLength);
  playSoundEx(changetype<usize>(bytes), bytes.byteLength, volume, 0,
    instrument < 3 ? <f32>Math.pow(2, <f64>(note - 69) / 12) : 1, 0, 0.003);
}
function releaseSound(note: i32): void {
  const bytes = String.UTF8.encode(soundId(note));
  updateSound(changetype<usize>(bytes), bytes.byteLength, 0,
    instrument < 3 ? <f32>Math.pow(2, <f64>(note - 69) / 12) : 1, 0, 0.16);
}
function release(note: i32): void {
  if (sustainPedal && note >= FIRST && note < FIRST + KEY_COUNT) {
    sustained[note - FIRST] = 1;
    return;
  }
  releaseSound(note);
}

function loadLesson(choice: i32): void {
  if (choice < 0 || choice >= CATALOG.length) {
    text("library-notice", "That lesson is not available. Choose another title.");
    return;
  }
  const selected = CATALOG[choice];
  if (selected.notes.length == 0) {
    text("library-notice", "This lesson has no playable notes. Choose another title.");
    return;
  }
  lesson = choice;
  melody = selected.notes;
  fingers = selected.fingers;
  lengths = selected.beats;
  guide = selected.guide;
  guideFingers = selected.guideFingers;
  measureBeats = <f32>selected.numerator * 4 / <f32>selected.denominator;
  tempo = selected.tempo;
  starts = new Array<f32>(melody.length);
  totalBeats = 0;
  for (let i = 0; i < melody.length; i++) {
    starts[i] = totalBeats;
    totalBeats += lengths[i];
  }
  text("song-title", selected.title);
  text("song-author", selected.author);
  text("time-top", selected.numerator.toString());
  text("time-bottom", selected.denominator.toString());
  const previewCount: i32 = min(32, melody.length);
  for (let i = 0; i < 32; i++) {
    setVisible(mini[i], i < previewCount ? 1 : 0);
    if (i < previewCount) {
      const noteIndex = previewCount == 1 ? 0 : i * (melody.length - 1) / (previewCount - 1);
      setX(mini[i], 421 + starts[noteIndex] / totalBeats * 590);
      setY(mini[i], max(<f32>838, min(<f32>866, 842 + (76 - <f32>melody[noteIndex]) * 1.15)));
      setFill(mini[i], COLORS[melody[noteIndex] % 12]);
    }
  }
  for (let i = 0; i < 8; i++) shown[i] = -99;
  reset();
  drawNotes();
}

function reset(): void {
  stopAll();
  index = 0; score = 0; hits = 0; attempts = 0; streak = 0;
  completed = false; playing = true; elapsed = 0; visualIndex = 0;
  currentHit = false; demoStarted = false; lastBeat = -1; previousSecond = -1;
  feedbackFrames = 0; flashFrames = 0; overlay = 0;
  visible("modal", false);
  refresh();
}

function hint(): void {
  if (mode == 3) {
    text("feedback", "Play anything you like. Every key is yours.");
    text("hint-note", "FREE");
  } else if (completed) {
    text("feedback", "Beautiful work. Your next chapter is waiting.");
    text("hint-note", "OK");
  } else {
    const note = melody[index];
    text("hint-note", noteName(note));
    setFill(node("hint-note-bg"), COLORS[note % 12]);
    text("feedback", !playing ? (mode == 2 ? "Demo paused. Press play to keep listening."
      : "Practice paused. Explore the keys, or press play.")
      : mode == 2 ? "Demo: " + noteName(note) + "  /  finger " + fingers[index].toString() + ". Follow the key."
      : "Play " + noteName(note) + " with finger " + fingers[index].toString() + "  /  key " + shortcut(note));
  }
  text("coach", mode == 0 ? "No rush. The music waits for you."
    : mode == 1 ? "Stay with the beat. Every note is a fresh start."
    : mode == 2 ? "Watch the keys. Stop demo when you're ready to try."
    : "Explore melodies, chords, and rhythms at your own pace.");
}

function refresh(): void {
  text("tempo", tempo.toString() + " BPM");
  text("instrument-label", instrument == 0 ? "GRAND PIANO  ›" : instrument == 1 ? "ORGAN  ›"
    : instrument == 2 ? "SYNTH  ›" : instrument == 3 ? "DRUM KIT  ›" : "808 DRUMS  ›");
  text("score", score.toString());
  text("canvas-score", score.toString());
  text("canvas-streak", multiplier().toString() + "x");
  text("accuracy", attempts == 0 ? "--" : accuracy().toString() + "%");
  text("note-count", (completed ? melody.length : index + 1).toString() + " / " + melody.length.toString() + " notes");
  text("mode-label", mode == 0 ? "Wait for me" : mode == 1 ? "Play along" : mode == 2 ? "Listen" : "Free play");
  visible("pause-icon", playing);
  visible("play-icon", !playing);
  visible("demo-control", mode != 2 || completed);
  visible("stop-demo-control", mode == 2 && !completed);
  setFill(node("loop-face"), looping ? 0x334C43FF : 0x192333FF);
  setFill(node("loop-icon"), looping ? 0x7BD5A8FF : 0x9DAABCFF);
  setScale(node("streak-fill"), <f32>max(1, streak % 4) / 4, 1);
  setAlpha(node("streak-fill"), streak > 0 ? 1 : 0.18);
  for (let i = 0; i < 3; i++) {
    setFill(node("star" + i.toString()), hits >= (i + 1) * melody.length / 3 ? 0xEAAE37FF : 0xD5DEEAFF);
  }
  hint();
  updateKeys();
  updateTime();
  updatePlainDisplay();
}

function updatePlainDisplay(): void {
  if (view != 3) return;
  text("plain-reference", instrument < 3
    ? viewportWidth < 560 ? "A4 / 440 Hz" : "A4 output reference / 440 Hz"
    : viewportWidth < 560 ? "Percussion output" : "Percussion output / no pitch reference");
  let activeCount = 0;
  let activeNames = "";
  for (let i = 0; i < KEY_COUNT; i++) {
    if (keyHeld[i] == 0) continue;
    if (activeCount < 6) activeNames += (activeNames.length == 0 ? "" : "  /  ") + noteName(FIRST + i);
    activeCount++;
  }
  text("plain-chord", activeCount == 0 ? "Ready to play" : activeNames);
  text("plain-active-notes", activeCount == 0 ? "No keys held"
    : activeCount.toString() + (activeCount == 1 ? " active note" : " active notes"));
  for (let i = 0; i < 8; i++) {
    const motion: f32 = activeCount == 0 ? <f32>0.12 : <f32>0.32 + <f32>(activeCount % 5) * <f32>0.11
      + <f32>Math.abs(Math.sin(<f64>(clock + i * 7) * 0.14)) * <f32>0.32;
    setScale(node("plain-meter" + i.toString()), 1, motion);
    setAlpha(node("plain-meter" + i.toString()), activeCount == 0 ? <f32>0.24 : <f32>0.72 + motion * <f32>0.25);
  }
  text("sustain-label", sustainPedal ? "Sustain On" : "Sustain Off");
  setFill(node("sustain-bg"), sustainPedal ? 0x244839FF : 0x172238FF);
  setFill(node("sustain-dot"), sustainPedal ? 0x37D0A0FF : 0x68778FFF);
}

function updateTime(): void {
  const beat = completed ? totalBeats : starts[index] + elapsed;
  const measures = <i32>Math.ceil(totalBeats / measureBeats);
  text("measure", "MEASURE " + min(measures, <i32>(beat / measureBeats) + 1).toString()
    + " / " + measures.toString());
  text("time", timeLabel(beat) + " / " + timeLabel(totalBeats));
  setScale(node("mini-progress"), max(<f32>0.003, beat / totalBeats), 1);
  setX(node("mini-cursor"), 417 + min(<f32>1, beat / totalBeats) * 600);
  text("progress-label", (<i32>(beat / totalBeats * 100)).toString() + "% COMPLETE");
}

function updateKeys(): void {
  for (let i = 0; i < KEY_COUNT; i++) {
    const note = FIRST + i;
    const finger = guide.indexOf(note);
    const guideFinger = finger >= 0 ? guideFingers[finger] : 0;
    const active = keyHeld[i] != 0 || replayUntil[i] != 0 || (flashFrames > 0 && flashNote == note)
      || (mode == 2 && playing && demoStarted && !completed && melody[index] == note);
    const expected = mode != 3 && !completed && melody[index] == note;
    const guided = playing && expected;
    const colored = active || guided;
    const labelColor: u32 = colored ? 0xFFFFFFFF : black(note) ? 0xB9C4D3FF : 0x718096FF;
    setFill(keyTint[i], COLORS[note % 12]);
    setAlpha(keyTint[i], active ? 1 : guided ? 0.92 : 0);
    setFill(keyLabel[i], labelColor);
    setFill(keyFinger[i], labelColor);
    setFill(keyShortcut[i], colored ? 0xFFFFFFCC : black(note) ? 0x90A0B3FF : 0xA0ABB9FF);
    setVisible(keyLabel[i], labels ? 1 : 0);
    setVisible(keyShortcut[i], labels ? 1 : 0);
    write(keyFinger[i], mode == 3 ? "" : expected && hands ? fingers[index].toString()
      : hands && finger >= 0 ? guideFinger.toString() : "");
  }
  text("hand-current", completed ? "Nicely played!" : noteName(melody[index]) + "  /  Finger " + fingers[index].toString());
  for (let i = 0; i < 5; i++) {
    setAlpha(node("finger" + (i + 1).toString()), !completed && fingers[index] == i + 1 ? 1 : 0.3);
  }
}

function next(): void {
  if (index + 1 == melody.length) {
    if (looping) { reset(); return; }
    completed = true; playing = false;
    text("result-title", mode == 2 ? "Now, make it yours." : "A little better. Every note.");
    text("result-detail", mode == 2 ? "You've heard the melody. Try it in Wait for me mode."
      : "You played " + hits.toString() + " of " + melody.length.toString() + " notes.");
    text("result-score", score.toString());
    text("result-accuracy", attempts == 0 ? "--" : accuracy().toString() + "%");
    showOverlay(4);
  } else {
    index++;
    elapsed = 0; currentHit = false; demoStarted = false;
  }
  refresh();
}

function press(note: i32): void {
  if (overlay != 0) return;
  if (note >= FIRST && note < FIRST + KEY_COUNT) sustained[note - FIRST] = 0;
  sound(note);
  if (recording) recordPress(note);
  flashNote = note; flashFrames = 12;
  if (!playing || completed || mode == 2 || mode == 3 || currentHit) { updateKeys(); return; }
  attempts++;
  if (note == melody[index]) {
    hits++; streak++; score += 100 * multiplier();
    currentHit = true;
    if (mode == 0) next();
    else refresh();
    if (!completed) {
      text("feedback", mode == 1 ? "Lovely! Stay with the beat."
        : "Lovely!  Next: " + noteName(melody[index]) + "  /  finger " + fingers[index].toString());
      feedbackFrames = 30;
    }
  } else {
    streak = 0;
    refresh();
    text("feedback", "Almost. Find " + noteName(melody[index]) + "  /  key " + shortcut(melody[index]));
    feedbackFrames = 75;
  }
  updateKeys();
}

function pitchAt(pointX: f32, pointY: f32): i32 {
  const x = (pointX - keyboardOffsetX) / keyboardScaleX;
  const y = (pointY - keyboardParentY - keyboardOffsetY) / keyboardScaleY;
  if (x < KEY_X || x >= KEY_X + 25 * KEY_STEP || y < KEY_Y || y > KEY_Y + 194) return -1;
  if (y < KEY_Y + 126) {
    for (let note = FIRST; note < FIRST + KEY_COUNT; note++) {
      if (black(note) && x >= keyX(note) && x < keyX(note) + 38) return note;
    }
  }
  const white = <i32>((x - KEY_X) / KEY_STEP);
  return FIRST + (white / 7) * 12 + WHITE_PITCHES[white % 7];
}

function pointerPitch(): i32 { return pitchAt(pointerX(), pointerY()); }

export function onTouch(id: i32, x: f32, y: f32, pressed: i32): void {
  if (id < 0) return;
  let slot = -1;
  let free = -1;
  for (let i = 0; i < 32; i++) {
    if (touchActive[i] != 0 && touchIds[i] == id) { slot = i; break; }
    if (free < 0 && touchActive[i] == 0) free = i;
  }
  if (pressed == 0) {
    if (slot >= 0) touchActive[slot] = 0;
    return;
  }
  if (slot < 0) slot = free;
  if (slot < 0) return;
  touchActive[slot] = 1;
  touchIds[slot] = id;
  touchX[slot] = x;
  touchY[slot] = y;
}

export function pointerPress(): void {
  if (overlay != 0) return;
  pointerNote = pointerPitch();
  if (pointerNote < 0) return;
  suppressClick = pointerNote;
  if (keyHeld[pointerNote - FIRST] == 0) press(pointerNote);
  keyHeld[pointerNote - FIRST] = 1;
  updateKeys();
}

function activate(note: i32): void {
  if (suppressClick == note) { suppressClick = -1; return; }
  press(note);
}

function drawNotes(): void {
  const base = <i32>Math.floor(visualIndex) - 1;
  const fraction = visualIndex - <f32>max(0, base + 1);
  const visualBeat = starts[max(0, base + 1)] + fraction * lengths[max(0, base + 1)];
  for (let i = 0; i < 8; i++) {
    const absolute = base + i;
    if (absolute < 0 || absolute >= melody.length) { setVisible(noteRoot[i], 0); continue; }
    const note = melody[absolute];
    if (shown[i] != absolute) {
      shown[i] = absolute;
      setFill(noteBody[i], COLORS[note % 12]);
      write(noteText[i], NAMES[note % 12]);
    }
    const staffStep = (note / 12 - 5) * 7 + STAFF_POSITIONS[note % 12];
    let x: f32 = 368 + (<f32>absolute - visualIndex) * 176;
    let y: f32 = 424 - <f32>staffStep * 12 - 17;
    let inBounds = x >= 164 && x < 1538;
    if (view == 1) {
      const height: f32 = max(<f32>34, lengths[absolute] * 82);
      const noteCenter = keyX(note) + (black(note) ? 19 : 30);
      x = (keyboardOffsetX + noteCenter * keyboardScaleX) / pianoContentScaleX;
      y = waterfallTargetY - (starts[absolute] - visualBeat) * 115 - height;
      setScale(noteBody[i], (black(note) ? 0.19 : 0.32) * keyboardScaleX / pianoContentScaleX, height / 34);
      const top = viewportKnown && portraitLayout ? viewportHeight * 0.22 : 220;
      inBounds = y + height >= top && y < waterfallTargetY;
    } else setScale(noteBody[i], 1, 1);
    setX(noteRoot[i], x); setY(noteRoot[i], y);
    setVisible(noteRoot[i], inBounds ? 1 : 0);
    setAlpha(noteRoot[i], absolute < index ? 0.25 : absolute == index ? 1 : 0.83);
    setVisible(noteBody[i], view == 2 ? 0 : 1);
    setVisible(noteText[i], view == 2 ? 0 : 1);
    setVisible(noteHead[i], view == 2 ? 1 : 0);
    setVisible(noteSharp[i], view == 2 && black(note) ? 1 : 0);
    setVisible(noteLedger[i], view == 2 && note < 62 ? 1 : 0);
  }
}

function setView(value: i32): void {
  if (view != 3 && value == 3) {
    savedMode = mode;
    mode = 3;
    stopAll();
  } else if (view == 3 && value != 3) {
    mode = savedMode;
    stopAll();
  }
  view = value;
  const plainView = view == 3;
  visible("practice-room", !plainView);
  visible("practice-transport", true);
  visible("right-hand-coach", !plainView);
  visible("scoreboard", !portraitLayout);
  visible("plain-mode-display", plainView);
  visible("piano-header-band", !plainView);
  visible("piano-header-rule", !plainView);
  visible("plain-keyboard-header", plainView);
  visible("plain-keyboard-rule", plainView);
  visible("plain-motto", plainView);
  visible("plain-input-help", plainView);
  setX(node("recorder"), plainView ? 1204 : 392);
  setY(node("recorder"), plainView ? 31 : 563);
  visible("plain-backdrop", plainView);
  visible("plain-scroll-left", false);
  visible("plain-scroll-right", false);
  visible("staff", view != 1 && !plainView);
  visible("staff-cursor", view != 1 && !plainView);
  visible("waterfall-lanes", view == 1);
  setX(node("tab-active"), view == 0 ? 466 : view == 1 ? 593 : view == 2 ? 720 : 847);
  setScale(node("tab-active"), plainView ? 0.88 : 1, 1);
  text("view-description", view == 0 ? "SHEET + FLOW" : view == 1 ? "FOLLOW THE FALLING NOTES" : "READ THE MELODY");
  applyKeyboardLayout();
  refresh();
  drawNotes();
}
export function sheetFlow(): void { setView(0); }
export function waterfall(): void { setView(1); }
export function sheetOnly(): void { setView(2); }
export function plain(): void { setView(view == 3 ? 0 : 3); }

function applyKeyboardLayout(): void {
  const plainView = view == 3;
  zoomed = !viewportKnown ? plainView : zoomOverride < 0 ? portraitLayout : zoomOverride == 1;
  const fitScale = viewportWidth / (25 * KEY_STEP);
  const plainPanelTop = portraitLayout ? <f32>224 : <f32>96;
  const plainPanelHeight = portraitLayout ? <f32>156
    : viewportHeight < 600 ? <f32>52 : min(<f32>130, viewportHeight * <f32>0.32);
  const plainKeyboardTop = portraitLayout
    ? max(viewportHeight * 0.22, plainPanelTop + plainPanelHeight + 74)
    : plainPanelTop + plainPanelHeight + 74;
  const plainKeyboardBottom = portraitLayout ? viewportHeight - 170
    : viewportHeight < 600 ? viewportHeight - 120 : viewportHeight - 185;
  const headerY = portraitLayout ? viewportHeight * <f32>0.52
    : viewportHeight < 600 ? viewportHeight * <f32>0.35 : min(<f32>554, viewportHeight * <f32>0.62);
  if (plainView && !viewportKnown) {
    keyboardScaleX = PLAIN_SCALE_X;
    keyboardScaleY = PLAIN_SCALE_Y;
  } else if (plainView) {
    keyboardScaleX = zoomed
      ? max(<f32>1.35, min(<f32>4, viewportWidth / ((portraitLayout ? 8 : 10) * KEY_STEP)))
      : fitScale;
    keyboardScaleY = max(<f32>0.3, (plainKeyboardBottom - plainKeyboardTop) / <f32>194);
  } else if (portraitLayout) {
    keyboardScaleX = zoomed ? max(<f32>1.25, min(<f32>2, viewportWidth / (12 * KEY_STEP))) : fitScale;
    keyboardScaleY = max(<f32>0.7, min(<f32>1.65,
      (viewportHeight - headerY - 145) / <f32>194));
  } else {
    keyboardScaleX = zoomed ? max(<f32>1.25, min(<f32>4, viewportWidth / (10 * KEY_STEP))) : fitScale;
    keyboardScaleY = max(<f32>0.45, min(<f32>1,
      (viewportHeight - headerY - 145) / <f32>194));
  }

  keyboardParentY = plainView ? (viewportKnown ? 0 : -458)
    : headerY - 554;
  const keyTop = plainView && viewportKnown ? plainKeyboardTop
    : plainView ? PLAIN_KEY_Y : headerY + 50;
  const focusNote = !plainView && melody.length > 0 ? melody[index] : 72;
  const plainFocusNote = melody.length > 0 ? melody[index] : 72;
  const middleKeyX = zoomed
    ? keyX(focusNote) + (black(focusNote) ? 19 : 30)
    : KEY_X + 12.5 * KEY_STEP;

  scrollMaximum = max(<f32>0, 25 * KEY_STEP * keyboardScaleX - viewportWidth);
  const scrollable = zoomed && scrollMaximum > 0;
  if (scrollable && !plainView) {
    const keyBottomLimit = viewportHeight - 153;
    const availableKeyHeight = max(<f32>0, keyBottomLimit - keyTop);
    const minimumKeyScale = viewportHeight < 600 ? <f32>0.2 : portraitLayout ? <f32>0.7 : <f32>0.45;
    keyboardScaleY = max(minimumKeyScale, min(keyboardScaleY, availableKeyHeight / <f32>194));
  }
  keyboardOffsetY = !viewportKnown && plainView
    ? PLAIN_KEY_Y + 458 - KEY_Y * keyboardScaleY
    : keyTop - keyboardParentY - KEY_Y * keyboardScaleY;
  if (scrollable) {
    if (plainView && viewportKnown && zoomed) {
      const noteCenter = keyX(plainFocusNote) + (black(plainFocusNote) ? 19 : 30);
      scrollOffset = max(<f32>0, min(scrollMaximum,
        noteCenter * keyboardScaleX - viewportWidth / 2 - KEY_X * keyboardScaleX));
    } else {
      scrollOffset = min(scrollMaximum, scrollMaximum / 2);
    }
    keyboardOffsetX = -scrollOffset - KEY_X * keyboardScaleX;
  } else {
    scrollOffset = 0;
    keyboardOffsetX = viewportWidth / 2 - middleKeyX * keyboardScaleX;
  }

  const roomScaleY = portraitLayout ? max(<f32>0.65, (headerY - 96) / 454) : 1;
  const horizontalScale: f32 = viewportWidth / <f32>1600;
  pianoContentScaleX = horizontalScale;
  setX(node("hand-panel"), max(<f32>16, viewportWidth - <f32>378));
  waterfallTargetY = headerY - 18;
  waterfallScaleY = waterfallTargetY / 526;
  setScale(node("practice-room"), horizontalScale, 1);
  setScale(node("practice-backdrop"), 1, roomScaleY);
  setScale(node("waterfall-lanes"), 1, waterfallScaleY);
  const dialogScale = viewportKnown
    ? min(<f32>1, min((viewportWidth - 32) / <f32>720, (viewportHeight - 32) / <f32>566))
    : <f32>1;
  const dialogX = viewportWidth / 2 - <f32>800 * dialogScale;
  const dialogY = viewportHeight / 2 - <f32>450 * dialogScale;
  setScale(node("modal"), dialogScale, dialogScale);
  setX(node("modal"), dialogX); setY(node("modal"), dialogY);
  setScale(node("modal-shade"), viewportWidth / (<f32>1600 * dialogScale),
    viewportHeight / (<f32>900 * dialogScale));
  setX(node("modal-shade"), -dialogX / dialogScale);
  setY(node("modal-shade"), -dialogY / dialogScale);
  setScale(node("lesson-navigation-layout"), portraitLayout || viewportWidth < 1000 ? <f32>1 : horizontalScale, 1);
  setScale(node("practice-transport"), viewportWidth < 1000 ? <f32>1 : horizontalScale, 1);
  setY(node("practice-transport"), viewportHeight - 900);
  if (viewportWidth < 1000) {
    setScale(node("transport-backdrop"), horizontalScale, 1);
    setScale(node("transport-rule"), horizontalScale, 1);
    setX(node("play-control"), 12);
    setX(node("restart-control"), 68);
    setX(node("loop-control"), 118);
    setX(node("mode-control"), 170);
    visible("scrubber", false);
    visible("time", false);
    visible("progress-label", false);
    visible("accuracy", false);
    visible("hands-control", false);
  }
  setScale(node("plain-mode-display"), 1, 1);
  setY(node("plain-mode-display"), plainPanelTop);
  setScale(node("plain-panel-backdrop"), horizontalScale, plainPanelHeight / 340);
  setX(node("plain-chord-heading"), 24); setY(node("plain-chord-heading"), 60);
  setX(node("plain-chord"), 24); setY(node("plain-chord"), 80);
  setScale(node("plain-chord"), 1, 1);
  setX(node("plain-output-heading"), viewportWidth * <f32>0.60); setY(node("plain-output-heading"), 60);
  setX(node("plain-active-notes"), viewportWidth * <f32>0.60); setY(node("plain-active-notes"), 84);
  setX(node("plain-reference"), viewportWidth * <f32>0.60); setY(node("plain-reference"), 110);
  setX(node("sustain-control"), max(<f32>16, viewportWidth - 210));
  visible("plain-reference", true);
  if (portraitLayout) {
    setX(node("plain-chord-heading"), 24); setY(node("plain-chord-heading"), 60);
    setX(node("plain-chord"), 24); setY(node("plain-chord"), 80);
    setX(node("plain-output-heading"), viewportWidth * <f32>0.67); setY(node("plain-output-heading"), 60);
    setX(node("plain-active-notes"), viewportWidth * <f32>0.67); setY(node("plain-active-notes"), 84);
    setX(node("plain-reference"), 20); setY(node("plain-reference"), 136);
    setX(node("sustain-control"), viewportWidth - 120);
    setY(node("sustain-control"), 8);
    setScale(node("sustain-control"), <f32>0.52, 1);
    setScale(node("plain-chord"), <f32>0.86, <f32>0.86);
    for (let i = 0; i < 8; i++) visible("plain-meter" + i.toString(), false);
  } else {
    for (let i = 0; i < 8; i++) visible("plain-meter" + i.toString(), true);
    setY(node("sustain-control"), 20);
  }
  if (portraitLayout) {
    setX(node("plain-chord-heading"), 20); setY(node("plain-chord-heading"), 60);
    setX(node("plain-chord"), 20); setY(node("plain-chord"), 80);
    setX(node("plain-output-heading"), viewportWidth * <f32>0.67); setY(node("plain-output-heading"), 60);
    setX(node("plain-active-notes"), viewportWidth * <f32>0.67); setY(node("plain-active-notes"), 84);
    setX(node("plain-reference"), 20); setY(node("plain-reference"), 136);
    setX(node("sustain-control"), viewportWidth - 120); setY(node("sustain-control"), 8);
    setScale(node("sustain-control"), <f32>0.52, 1);
    setScale(node("plain-chord"), <f32>0.86, <f32>0.86);
  } else if (viewportHeight < 600) {
    setX(node("plain-chord-heading"), 160); setY(node("plain-chord-heading"), 4);
    setX(node("plain-chord"), 160); setY(node("plain-chord"), 28);
    setScale(node("plain-chord"), <f32>0.78, <f32>0.45);
    setX(node("plain-output-heading"), viewportWidth * <f32>0.66); setY(node("plain-output-heading"), 4);
    setX(node("plain-active-notes"), viewportWidth * <f32>0.66); setY(node("plain-active-notes"), 25);
    visible("plain-reference", false);
  }
  setScale(node("plain-backdrop"), 1, max(<f32>1, viewportHeight / 900));
  setY(node("plain-backdrop"), 0);
  const plainHeaderY = plainView && viewportKnown ? plainKeyboardTop - 74
    : plainView ? PLAIN_KEY_Y - 70 : 558;
  setY(node("plain-keyboard-header"), plainHeaderY);
  setY(node("plain-keyboard-rule"), plainHeaderY + 72);
  setX(node("plain-brand"), 32 / horizontalScale); setY(node("plain-brand"), plainHeaderY + 21);
  setScale(node("plain-brand"), 1 / horizontalScale, 1);
  setX(node("plain-header-divider"), 173 / horizontalScale);
  setX(node("instrument-control"), 190 / horizontalScale); setY(node("instrument-control"), plainHeaderY + 17);
  setScale(node("instrument-control"), 1 / horizontalScale, 1);
  setY(node("instrument-label"), 6);
  setX(node("plain-motto"), 460 / horizontalScale); setY(node("plain-motto"), plainHeaderY + 24);
  setScale(node("plain-motto"), 1 / horizontalScale, 1);
  setX(node("plain-input-help"), 1050 / horizontalScale); setY(node("plain-input-help"), plainHeaderY + 24);
  setScale(node("plain-input-help"), 1 / horizontalScale, 1);
  visible("plain-zoom-control", plainView);
  visible("zoom-control", !plainView);
  visible("sustain-control", plainView && (portraitLayout || viewportHeight >= 600));
  setX(node("plain-zoom-control"), max(<f32>16, viewportWidth - 330) / horizontalScale);
  setScale(node("plain-zoom-control"), 1 / horizontalScale, 1);
  setY(node("plain-zoom-control"), plainHeaderY + 16);
  setX(node("plain-zoom-label"), 18); setY(node("plain-zoom-label"), 9);
  const plainZoomPercent = <i32>Math.round(<f64>keyboardScaleX / max(<f32>0.01, fitScale) * 100);
  text("plain-zoom-label", zoomed ? "Zoom: " + plainZoomPercent.toString() + "%" : "Fit / Scroll");
  visible("plain-keyboard-header", plainView);
  visible("plain-keyboard-rule", plainView);
  visible("piano-header-band", !plainView);
  visible("piano-header-rule", !plainView);
  visible("plain-motto", plainView && !portraitLayout && viewportWidth >= 1000);
  visible("plain-input-help", false);
  visible("plain-zoom-control", plainView);
  visible("zoom-control", !plainView);
  setScale(node("zoom-control"), 1 / horizontalScale, 1);
  if (viewportWidth < 560) {
    setX(node("plain-brand"), 16 / horizontalScale);
    setX(node("plain-header-divider"), 70 / horizontalScale);
    setX(node("instrument-control"), 82 / horizontalScale);
    setScale(node("instrument-control"), <f32>0.72 / horizontalScale, 1);
    setScale(node("instrument-label"), <f32>1.39, 1);
    setX(node("plain-zoom-control"), (viewportWidth - 170) / horizontalScale);
    setScale(node("plain-zoom-control"), <f32>0.48 / horizontalScale, 1);
    setScale(node("plain-zoom-label"), <f32>2.08, 1);
    text("plain-zoom-label", zoomed ? "Wide Keys" : "Fit");
  }
  if (portraitLayout) {
    const statusY = viewportHeight * 0.115;
    setX(node("song-title"), 82); setY(node("song-title"), 12);
    setX(node("song-author"), 82); setY(node("song-author"), 52);
    setX(node("library-control"), 20); setY(node("library-control"), 20);
    const tabsScale = viewportWidth < 560 ? min(<f32>1, (viewportWidth - 16) / 501) : <f32>1;
    setScale(node("view-tabs-backdrop"), tabsScale, 1);
    setX(node("view-tabs-backdrop"), 8); setY(node("view-tabs-backdrop"), 108);
    setScale(node("flow-control"), tabsScale, 1);
    setX(node("flow-control"), 16 * tabsScale); setY(node("flow-control"), 112);
    setScale(node("waterfall-control"), tabsScale, 1);
    setX(node("waterfall-control"), 143 * tabsScale); setY(node("waterfall-control"), 112);
    setScale(node("sheet-control"), tabsScale, 1);
    setX(node("sheet-control"), 270 * tabsScale); setY(node("sheet-control"), 112);
    setScale(node("plain-control"), tabsScale, 1);
    setX(node("plain-control"), 397 * tabsScale); setY(node("plain-control"), 112);
    setScale(node("tab-active"), tabsScale, 1);
    setX(node("tab-active"), (view == 0 ? 16 : view == 1 ? 143 : view == 2 ? 270 : 397) * tabsScale);
    setY(node("tab-active"), 112);
    const tempoLeft = viewportWidth < 900 ? <f32>16 : viewportWidth - 222;
    setX(node("tempo-controls"), tempoLeft - 982);
    setY(node("tempo-controls"), viewportWidth < 560 ? 158 : viewportWidth < 900 ? 126 : 0);
    visible("scoreboard", false);
    visible("settings-control", false);
    setX(node("hand-pill"), 290 / horizontalScale); setY(node("hand-pill"), statusY - 6);
    setX(node("hand-label"), 307 / horizontalScale); setY(node("hand-label"), statusY);
    setX(node("measure"), max(<f32>540, viewportWidth - 190)); setY(node("measure"), statusY);
    setX(node("view-description"), (viewportWidth / 2 - 150) / horizontalScale);
    setY(node("view-description"), viewportHeight * 0.19);
    setX(node("canvas-streak"), 36 / horizontalScale); setY(node("canvas-streak"), viewportHeight * 0.2);
    setX(node("note-count"), 28 / horizontalScale); setY(node("note-count"), waterfallTargetY - 56);
    setX(node("coach"), max(<f32>16, viewportWidth / 2 - 250) / horizontalScale);
    setY(node("coach"), waterfallTargetY - 105);
    setX(node("recorder"), max(<f32>16, viewportWidth / 2 - 140));
    setY(node("recorder"), plainView ? plainPanelTop + plainPanelHeight - 36 : waterfallTargetY - 80);
  } else {
    if (!plainView && viewportKnown) {
      setX(node("recorder"), viewportWidth < 1000 ? <f32>16 : max(<f32>16, viewportWidth / 2 - 140));
      setY(node("recorder"), viewportHeight < 600 ? <f32>156 : waterfallTargetY - 80);
    }
    if (viewportWidth < 1000) {
      const selectedTab = view == 0 ? <f32>16 : view == 1 ? <f32>143 : view == 2 ? <f32>270 : <f32>397;
      setX(node("view-tabs-backdrop"), 16); setY(node("view-tabs-backdrop"), 108);
      setX(node("flow-control"), 16); setY(node("flow-control"), 112);
      setX(node("waterfall-control"), 143); setY(node("waterfall-control"), 112);
      setX(node("sheet-control"), 270); setY(node("sheet-control"), 112);
      setX(node("plain-control"), 397); setY(node("plain-control"), 112);
      setX(node("tab-active"), selectedTab); setY(node("tab-active"), 112);
      setX(node("tempo-controls"), viewportWidth - 424 - 982); setY(node("tempo-controls"), 26);
      setX(node("settings-control"), viewportWidth - 56); setY(node("settings-control"), 16);
      visible("scoreboard", false);
    } else {
      setX(node("view-tabs-backdrop"), 461); setY(node("view-tabs-backdrop"), 25);
      setX(node("tempo-controls"), 0); setY(node("tempo-controls"), 0);
    }
  }
  const textScaleX = <f32>1 / horizontalScale;
  setScale(node("hand-label"), textScaleX, 1);
  setScale(node("measure"), textScaleX, 1);
  setScale(node("canvas-streak"), textScaleX, 1);
  setScale(node("view-description"), textScaleX, 1);
  setScale(node("canvas-score"), textScaleX, 1);
  setScale(node("points-earned"), textScaleX, 1);
  setScale(node("time-top"), textScaleX, 1);
  setScale(node("time-bottom"), textScaleX, 1);
  setScale(node("note-count"), textScaleX, 1);
  setScale(node("coach"), textScaleX, 1);
  setScale(node("hint-note"), textScaleX, 1);
  setScale(node("feedback"), textScaleX, 1);
  setScale(node("help-control"), textScaleX, 1);
  for (let i = 0; i < 8; i++) setScale(node("note" + i.toString() + "/caption"), textScaleX, 1);
  if (viewportKnown && viewportWidth < 1000) {
    const actionLeft = max(<f32>16, viewportWidth - 358);
    const actionY = portraitLayout ? max(<f32>218, viewportHeight * <f32>0.25) + 54 : <f32>214;
    setX(node("help-control"), (actionLeft + 196) / horizontalScale);
    setY(node("help-control"), actionY + 4);
    visible("help-control", true);
  } else {
    setX(node("help-control"), 1420);
    setY(node("help-control"), 503);
  }
  const demoRightInset: f32 = !portraitLayout || plainView ? 108 : 56;
  const demoX = max(<f32>12, viewportWidth - demoRightInset);
  setX(node("demo-control"), demoX); setY(node("demo-control"), 16);
  setX(node("stop-demo-control"), demoX); setY(node("stop-demo-control"), 16);
  if (viewportWidth < 560) {
    const contentTop = portraitLayout ? max(<f32>218, viewportHeight * <f32>0.25) : <f32>160;
    visible("hand-pill", false); visible("hand-label", false);
    setX(node("canvas-score"), (viewportWidth - 72) / horizontalScale); setY(node("canvas-score"), contentTop - 54);
    setX(node("points-earned"), (viewportWidth - 148) / horizontalScale); setY(node("points-earned"), contentTop + 12);
    setX(node("measure"), 16 / horizontalScale); setY(node("measure"), contentTop + 48);
    setX(node("view-description"), (viewportWidth / 2 - 70) / horizontalScale); setY(node("view-description"), contentTop + 82);
    setX(node("note-count"), 16 / horizontalScale); setY(node("note-count"), waterfallTargetY - 48);
    visible("canvas-streak", false); visible("rhythm-caption-one", false);
    visible("rhythm-caption-two", false); visible("coach", false); visible("view-description", false);
    visible("guidance", false); visible("help-control", false);
  }
  visible("recorder", !plainView && viewportWidth >= 560);
  visible("settings-control", !portraitLayout || plainView);
  if (portraitLayout && plainView) {
    visible("scoreboard", true);
    setScale(node("scoreboard"), 0.5, 0.8);
    setX(node("scoreboard"), max(<f32>0, viewportWidth - 250 - 1327 * 0.5));
    setY(node("scoreboard"), 3);
    setX(node("settings-control"), viewportWidth - 56); setY(node("settings-control"), 16);
  }
  setScale(node("grand-piano-content"), pianoContentScaleX, 1);
  setX(node("grand-piano-content"), 0);
  setY(node("grand-piano-content"), keyboardParentY);
  setScale(node("piano"), keyboardScaleX / pianoContentScaleX, keyboardScaleY);
  setX(node("piano"), keyboardOffsetX / pianoContentScaleX);
  setY(node("piano"), keyboardOffsetY);
  const keyLabelScaleX = zoomed ? <f32>1 : min(viewportHeight < 600 && !portraitLayout ? <f32>1.5 : <f32>2,
    <f32>1 / max(<f32>0.1, keyboardScaleX));
  for (let i = 0; i < KEY_COUNT; i++) {
    const isBlackKey = black(FIRST + i);
    const labelScaleX = isBlackKey ? min(keyLabelScaleX, <f32>1.45) : keyLabelScaleX;
    const labelX = isBlackKey ? <f32>7 : <f32>22;
    const detailX = isBlackKey ? <f32>14 : <f32>26;
    setX(keyLabel[i], labelX / labelScaleX);
    setScale(keyLabel[i], labelScaleX, 1);
    setX(keyFinger[i], detailX / labelScaleX);
    setScale(keyFinger[i], labelScaleX, 1);
    setX(keyShortcut[i], detailX / labelScaleX);
    setScale(keyShortcut[i], labelScaleX, 1);
  }

  const trackWidth = max(<f32>1, viewportWidth - (portraitLayout ? 48 : 216));
  scrollTrackScale = trackWidth / 1384;
  scrollTrackX = portraitLayout ? 24 : 108;
  scrollTrackY = plainView && viewportKnown ? plainKeyboardBottom + 18
    : scrollable ? viewportHeight - 147 : portraitLayout ? headerY + 10 : 854;
  const contentWidth = <f32>25 * KEY_STEP * keyboardScaleX;
  scrollThumbWidth = min(trackWidth, trackWidth * viewportWidth / max(<f32>1, contentWidth));
  const thumbTravel = max(<f32>0, 1384 - scrollThumbWidth / scrollTrackScale);
  const scrollTrackLocalScale = scrollTrackScale / pianoContentScaleX;
  setScale(node("plain-scroll"), scrollTrackLocalScale, 1);
  setX(node("plain-scroll"), scrollTrackX / pianoContentScaleX - 8 * scrollTrackLocalScale);
  setY(node("plain-scroll"), scrollTrackY - keyboardParentY);
  setScale(node("plain-scroll-thumb"), scrollThumbWidth / (890 * scrollTrackScale), 1);
  setX(node("plain-scroll-thumb"), 8 + (scrollMaximum > 0 ? scrollOffset / scrollMaximum * thumbTravel : 0));
  visible("plain-scroll", scrollable);
  visible("plain-scroll-left", false);
  visible("plain-scroll-right", false);
  visible("zoom-control", !plainView);
  setX(node("zoom-control"), max(<f32>16, viewportWidth - 166) / pianoContentScaleX);
  setY(node("zoom-control"), portraitLayout ? headerY + 4 - keyboardParentY : 558);
  text("zoom-label", zoomed ? "Zoom" : "Fit");
  const zoomPercent = <i32>Math.round(<f64>keyboardScaleX / max(<f32>0.01, fitScale) * 100);
  text("plain-zoom-label", zoomed ? "Zoom: " + zoomPercent.toString() + "%" : "Fit / Scroll");
}

export function onResize(): void {
  const width = stageWidth();
  const height = stageHeight();
  if (!(width > 0) || !(height > 0)) return;
  const wasPortrait = portraitLayout;
  viewportWidth = width;
  viewportHeight = height;
  portraitLayout = height > width;
  viewportKnown = true;
  if (wasPortrait != portraitLayout) zoomOverride = -1;
  applyKeyboardLayout();
  drawNotes();
}

export function toggleZoom(): void {
  zoomOverride = zoomed ? 0 : 1;
  applyKeyboardLayout();
}

function setScroll(value: f32): void {
  scrollOffset = max(<f32>0, min(scrollMaximum, value));
  keyboardOffsetX = -scrollOffset - KEY_X * keyboardScaleX;
  setX(node("piano"), keyboardOffsetX / pianoContentScaleX);
  const thumbTravel = max(<f32>0, 1384 - scrollThumbWidth / scrollTrackScale);
  setX(node("plain-scroll-thumb"), 8 + (scrollMaximum > 0 ? scrollOffset / scrollMaximum * thumbTravel : 0));
}
function canScrollKeyboard(): bool { return zoomed && scrollMaximum > 0; }
export function scrollLeft(): void { if (canScrollKeyboard()) setScroll(scrollOffset - 200); }
export function scrollRight(): void { if (canScrollKeyboard()) setScroll(scrollOffset + 200); }
export function scrollToPointer(): void {
  if (!canScrollKeyboard()) return;
  scrollDragging = true;
  const thumbTravel = max(<f32>1, 1384 - scrollThumbWidth / scrollTrackScale);
  setScroll((pointerX() - scrollTrackX - scrollThumbWidth / 2) / (thumbTravel * scrollTrackScale) * scrollMaximum);
}
export function __la_ext_action_toggleZoom(_target: u32): void { toggleZoom(); }
export function tempoDown(): void { tempo = max(40, tempo - 4); refresh(); }
export function tempoUp(): void { tempo = min(160, tempo + 4); refresh(); }
export function toggleLoop(): void { looping = !looping; refresh(); }
export function toggleSustain(): void {
  sustainPedal = !sustainPedal;
  if (!sustainPedal) {
    for (let i = 0; i < KEY_COUNT; i++) {
      if (sustained[i] == 0) continue;
      releaseSound(FIRST + i);
      sustained[i] = 0;
    }
  }
  updatePlainDisplay();
}
export function cycleMode(): void {
  mode = (mode + 1) % 4;
  elapsed = 0; demoStarted = false; lastBeat = -1;
  if (mode == 0 && currentHit && !completed) next();
  stopAll(); refresh();
}
export function togglePlay(): void {
  if (completed) { reset(); return; }
  playing = !playing;
  if (!playing) stopAll();
  demoStarted = false;
  refresh();
}
export function restart(): void { reset(); }
export function startDemo(): void { mode = 2; reset(); }
export function retryPractice(): void { mode = 0; reset(); }
export function seek(): void {
  if (overlay != 0) return;
  const position = max(<f32>0, min(<f32>0.999, (pointerX() - 417) / 600)) * totalBeats;
  let target: i32 = 0;
  for (let i = 0; i < melody.length; i++) if (starts[i] <= position) target = i;
  reset();
  index = target; visualIndex = <f32>target;
  refresh(); drawNotes();
}
function showOverlay(kind: i32): void {
  stopRecording();
  stopReplay();
  if (overlay == 0) resumeAfterModal = playing;
  overlay = kind; playing = false;
  if (kind != 4) stopAll();
  visible("modal", true);
  visible("library-panel", kind == 1);
  visible("settings-panel", kind == 2);
  visible("help-panel", kind == 3);
  visible("result-panel", kind == 4);
  visible("export-panel", kind == 5);
  refresh();
}
export function closeOverlay(): void {
  overlay = 0;
  playing = resumeAfterModal && !completed;
  demoStarted = false;
  visible("modal", false);
  refresh();
}
function renderLibrary(): void {
  visible("custom-import-panel", libraryCategory == 4);
  if (libraryCategory == 4) {
    libraryMatches = [];
    setY(node("library-category-active"), 337 + <f32>libraryCategory * 42);
    text("library-summary", "Custom import / paste a converter entry for this session only");
    text("library-notice", customLesson < 0 ? "Paste a TypeScript Lesson Entry and press Add temporary lesson."
      : "Your temporary lesson is ready in this session. Import again to replace it.");
    visible("library-page-label", false);
    visible("library-previous", false);
    visible("library-next", false);
    for (let row = 0; row < LIBRARY_PAGE_SIZE; row++) visible("library-row" + row.toString(), false);
    return;
  }
  visible("custom-import-panel", false);
  libraryMatches = [];
  for (let i = 0; i < CATALOG.length; i++) {
    if (CATALOG[i].notes.length > 0 && (libraryCategory == 0 || CATALOG[i].category == libraryCategory)) {
      libraryMatches.push(i);
    }
  }
  const pages: i32 = max(1, (libraryMatches.length + LIBRARY_PAGE_SIZE - 1) / LIBRARY_PAGE_SIZE);
  libraryPage = max(0, min(libraryPage, pages - 1));
  setY(node("library-category-active"), 337 + <f32>libraryCategory * 42);
  text("library-summary", CATEGORY_NAMES[libraryCategory] + " / " + libraryMatches.length.toString()
    + " playable excerpts");
  text("library-page-label", "Page " + (libraryPage + 1).toString() + " of " + pages.toString());
  visible("library-page-label", libraryMatches.length > 0);
  visible("library-previous", libraryPage > 0);
  visible("library-next", libraryPage + 1 < pages);
  text("library-notice", libraryMatches.length == 0 ? "No playable songs are available in this group."
    : "Choose a song, then practice or use Auto play.");
  for (let row = 0; row < LIBRARY_PAGE_SIZE; row++) {
    const prefix = "library-row" + row.toString();
    const position = libraryPage * LIBRARY_PAGE_SIZE + row;
    visible(prefix, position < libraryMatches.length);
    if (position >= libraryMatches.length) continue;
    const choice = libraryMatches[position];
    const item = CATALOG[choice];
    text(prefix + "/title", item.title);
    text(prefix + "/detail", item.author + " / " + item.notes.length.toString()
      + " notes / " + (item.level == 3 ? "Intermediate" : "Beginner"));
    setFill(node(prefix + "/accent"), choice == lesson ? 0x79A58DFF : 0x998ABDFF);
  }
}
function setLibraryCategory(category: i32): void {
  libraryCategory = category;
  libraryPage = 0;
  renderLibrary();
}
function importFail(message: string): void {
  importOk = false;
  text("custom-lesson-status", message);
}
function skipImportSpace(): void {
  while (importCursor < importSource.length && importSource.charCodeAt(importCursor) <= 32) importCursor++;
}
function acceptImport(char: i32): bool {
  skipImportSpace();
  if (importCursor < importSource.length && importSource.charCodeAt(importCursor) == char) {
    importCursor++;
    return true;
  }
  return false;
}
function requireImport(char: i32, message: string): void {
  if (!acceptImport(char)) importFail(message);
}
function parseQuoted(): string {
  if (!importOk) return "";
  skipImportSpace();
  if (importCursor >= importSource.length || importSource.charCodeAt(importCursor) != 34) {
    importFail("Expected a quoted text field from the converter.");
    return "";
  }
  importCursor++;
  let result = "";
  while (importCursor < importSource.length) {
    const code = importSource.charCodeAt(importCursor);
    if (code == 34) {
      importCursor++;
      return result;
    }
    if (code == 92 && importCursor + 1 < importSource.length) {
      importCursor++;
      result += importSource.charAt(importCursor);
    } else {
      result += importSource.charAt(importCursor);
    }
    importCursor++;
  }
  importFail("The pasted lesson has an unterminated quoted field.");
  return "";
}
function parseNumber(): f64 {
  if (!importOk) return 0;
  skipImportSpace();
  let sign: f64 = 1;
  if (importCursor < importSource.length) {
    const signCode = importSource.charCodeAt(importCursor);
    if (signCode == 45 || signCode == 43) {
      sign = signCode == 45 ? -1 : 1;
      importCursor++;
    }
  }
  let value: f64 = 0;
  let digits = 0;
  while (importCursor < importSource.length) {
    const code = importSource.charCodeAt(importCursor);
    if (code < 48 || code > 57) break;
    value = value * 10 + <f64>(code - 48);
    digits++;
    importCursor++;
  }
  if (importCursor < importSource.length && importSource.charCodeAt(importCursor) == 46) {
    importCursor++;
    let place: f64 = 0.1;
    while (importCursor < importSource.length) {
      const code = importSource.charCodeAt(importCursor);
      if (code < 48 || code > 57) break;
      value += <f64>(code - 48) * place;
      place *= 0.1;
      digits++;
      importCursor++;
    }
  }
  if (digits == 0) {
    importFail("Expected a number in the lesson entry.");
    return 0;
  }
  return sign * value;
}
function parseIntValue(): i32 { return <i32>Math.round(parseNumber()); }
function parseIntArray(): i32[] {
  const values: i32[] = [];
  requireImport(91, "Expected an array such as [60,62,64].");
  if (!importOk) return values;
  if (acceptImport(93)) return values;
  while (importOk) {
    values.push(parseIntValue());
    if (acceptImport(93)) return values;
    requireImport(44, "Expected commas between array values.");
  }
  return values;
}
function parseFloatArray(): f32[] {
  const values: f32[] = [];
  requireImport(91, "Expected a beat array such as [1,0.5,2].");
  if (!importOk) return values;
  if (acceptImport(93)) return values;
  while (importOk) {
    values.push(<f32>parseNumber());
    if (acceptImport(93)) return values;
    requireImport(44, "Expected commas between beat values.");
  }
  return values;
}
function validateCustomLesson(notes: i32[], fingers: i32[], beats: f32[],
  guideNotes: i32[], guideFingers: i32[], category: i32, level: i32, numerator: i32,
  denominator: i32, lessonTempo: i32): bool {
  if (notes.length == 0 || notes.length != fingers.length || notes.length != beats.length) {
    importFail("The lesson needs equal-length notes, fingers, and beats arrays.");
    return false;
  }
  if (category < 1 || category > 3 || level < 1 || level > 3) {
    importFail("Category and difficulty must be 1, 2, or 3.");
    return false;
  }
  if (lessonTempo < 40 || lessonTempo > 160 || numerator <= 0 || denominator <= 0 || guideNotes.length != guideFingers.length) {
    importFail("Tempo, meter, or guide-note data is outside the Swag range.");
    return false;
  }
  for (let i = 0; i < notes.length; i++) {
    if (notes[i] < 48 || notes[i] > 89 || fingers[i] < 1 || fingers[i] > 5 || !isFinite(beats[i]) || beats[i] <= 0) {
      importFail("Notes must be C3-F6, fingers 1-5, and beats positive.");
      return false;
    }
  }
  for (let i = 0; i < guideNotes.length; i++) {
    if (guideNotes[i] < 48 || guideNotes[i] > 89 || guideFingers[i] < 1 || guideFingers[i] > 5) {
      importFail("Guide notes must use C3-F6 and fingers 1-5.");
      return false;
    }
  }
  return true;
}
export function importCustomLesson(): void {
  importSource = readWidget("custom-lesson-input");
  importOk = true;
  importCursor = importSource.indexOf("new Lesson(");
  if (importCursor < 0) {
    importFail("Paste the converter's TypeScript Lesson Entry: new Lesson(...).");
    return;
  }
  importCursor += 11;
  const title = parseQuoted(); requireImport(44, "Expected title, then author.");
  const author = parseQuoted(); requireImport(44, "Expected author, then category.");
  const category = parseIntValue(); requireImport(44, "Expected category, then difficulty.");
  const level = parseIntValue(); requireImport(44, "Expected difficulty, then key signature.");
  const keySignature = parseQuoted(); requireImport(44, "Expected key signature, then time numerator.");
  const numerator = parseIntValue(); requireImport(44, "Expected time numerator, then denominator.");
  const denominator = parseIntValue(); requireImport(44, "Expected time denominator, then tempo.");
  const lessonTempo = parseIntValue(); requireImport(44, "Expected tempo, then notes.");
  const notes = parseIntArray(); requireImport(44, "Expected notes, then fingers.");
  const lessonFingers = parseIntArray(); requireImport(44, "Expected fingers, then beats.");
  const beats = parseFloatArray(); requireImport(44, "Expected beats, then guide notes.");
  const guideNotes = parseIntArray(); requireImport(44, "Expected guide notes, then guide fingers.");
  const customGuideFingers = parseIntArray(); requireImport(44, "Expected guide fingers, then source.");
  const source = parseQuoted();
  if (!importOk || !validateCustomLesson(notes, lessonFingers, beats, guideNotes, customGuideFingers,
    category, level, numerator, denominator, lessonTempo)) return;
  const entry = new Lesson(title, author, category, level, keySignature, numerator, denominator, lessonTempo,
    notes, lessonFingers, beats, guideNotes, customGuideFingers, source);
  text("custom-lesson-status", "Added temporary lesson: " + title + ". It will reset when you reload.");
  installCustomLesson(entry);
}
function installCustomLesson(entry: Lesson): void {
  if (customLesson < 0) {
    CATALOG.push(entry);
    customLesson = CATALOG.length - 1;
  } else {
    CATALOG[customLesson] = entry;
  }
  loadLesson(customLesson);
}
function pickLibraryRow(row: i32): void {
  if (overlay != 1) return;
  const position = libraryPage * LIBRARY_PAGE_SIZE + row;
  if (position < 0 || position >= libraryMatches.length) {
    text("library-notice", "No lesson is available in that row. Choose another group.");
    return;
  }
  loadLesson(libraryMatches[position]);
}
export function libraryAll(): void { setLibraryCategory(0); }
export function libraryExercises(): void { setLibraryCategory(1); }
export function libraryTraditional(): void { setLibraryCategory(2); }
export function libraryClassical(): void { setLibraryCategory(3); }
export function libraryCustom(): void { setLibraryCategory(4); }
export function __la_ext_action_libraryCustom(_h: u32): void { libraryCustom(); }
export function __la_ext_action_importCustomLesson(_h: u32): void { importCustomLesson(); }
export function libraryPrevious(): void { libraryPage--; renderLibrary(); }
export function libraryNext(): void { libraryPage++; renderLibrary(); }
export function libraryRowOne(): void { pickLibraryRow(0); }
export function libraryRowTwo(): void { pickLibraryRow(1); }
export function libraryRowThree(): void { pickLibraryRow(2); }
export function libraryRowFour(): void { pickLibraryRow(3); }
export function openLibrary(): void { renderLibrary(); showOverlay(1); }
export function openSettings(): void { showOverlay(2); }
export function openHelp(): void { showOverlay(3); }
export function lessonOne(): void { loadLesson(0); }
export function lessonTwo(): void { loadLesson(1); }
export function lessonThree(): void { loadLesson(2); }
export function toggleHands(): void {
  handPanel = !handPanel;
  visible("hand-panel", handPanel);
}
export function toggleFingerColors(): void { hands = !hands; settings(); updateKeys(); }
export function toggleLabels(): void { labels = !labels; settings(); updateKeys(); }
export function toggleMetronome(): void { metronome = !metronome; settings(); }
export function toggleInstructions(): void { instructions = !instructions; settings(); }
export function volumeDown(): void { volume = max(<f32>0, volume - 0.1); settings(); }
export function volumeUp(): void { volume = min(<f32>1, volume + 0.1); settings(); }
export function cycleInstrument(): void {
  stopAll();
  instrument = (instrument + 1) % 5;
  refresh();
}
function settings(): void {
  text("volume-label", (<i32>Math.round(volume * 100)).toString() + "%");
  text("metronome-label", metronome ? "On" : "Off");
  text("instructions-label", instructions ? "On" : "Off");
  text("labels-label", labels ? "On" : "Off");
  text("fingers-label", hands ? "On" : "Off");
  visible("guidance", instructions);
}

function say(message: string): void {
  text("feedback", message);
  updatePlainDisplay();
  feedbackFrames = 150;
}
function drawRecorder(): void {
  visible("record-control", !recording);
  visible("stop-record-control", recording);
  visible("replay-control", !replaying);
  visible("stop-replay-control", replaying);
  const ready: f32 = recordNotes.length > 0 ? 1 : 0.45;
  setAlpha(node("replay-control"), ready);
  setAlpha(node("export-control"), ready);
}
function recordPress(note: i32): void {
  if (recordNotes.length == 0) recordOrigin = clock;
  recordNotes.push(note);
  recordStarts.push(clock - recordOrigin);
  recordEnds.push(-1);
  if (recordNotes.length == 1) drawRecorder();
  if (recordNotes.length == RECORD_LIMIT) {
    stopRecording();
    say("Recording is full at " + RECORD_LIMIT.toString() + " notes. Replay or export it.");
  }
}
function recordRelease(note: i32): void {
  for (let i = recordNotes.length - 1; i >= 0; i--) {
    if (recordNotes[i] != note) continue;
    if (recordEnds[i] < 0) recordEnds[i] = clock - recordOrigin;
    return;
  }
}
export function startRecording(): void {
  if (overlay != 0) return;
  stopReplay();
  recordNotes = []; recordStarts = []; recordEnds = [];
  recordTempo = tempo;
  recording = true;
  drawRecorder();
  say("Recording. Play anything, then press Stop.");
}
export function stopRecording(): void {
  if (!recording) return;
  recording = false;
  drawRecorder();
  say(recordNotes.length == 0 ? "Nothing was recorded. Press Record to try again."
    : "Recorded " + recordNotes.length.toString() + " notes. Replay it, or export it as a lesson.");
}
export function replayRecording(): void {
  if (overlay != 0) return;
  stopRecording();
  if (recordNotes.length == 0) { say("Record a few notes first, then replay them."); return; }
  stopReplay();
  replaying = true; replayFrame = -1; replayCursor = 0;
  drawRecorder();
  say("Replaying your recording.");
}
export function stopReplay(): void {
  if (!replaying) return;
  replaying = false;
  for (let i = 0; i < KEY_COUNT; i++) {
    if (replayUntil[i] != 0 && replayFades[i] != 0) release(FIRST + i);
    replayUntil[i] = 0;
  }
  drawRecorder();
  updateKeys();
}
function stepReplay(): bool {
  replayFrame++;
  let changed = false, active = false;
  for (let i = 0; i < KEY_COUNT; i++) {
    if (replayUntil[i] != 0 && replayUntil[i] <= replayFrame) {
      if (replayFades[i] != 0) release(FIRST + i);
      replayUntil[i] = 0; changed = true;
    }
  }
  while (replayCursor < recordNotes.length && recordStarts[replayCursor] <= replayFrame) {
    const note = recordNotes[replayCursor], start = recordStarts[replayCursor], end = recordEnds[replayCursor];
    sound(note);
    replayUntil[note - FIRST] = end > start ? end : start + RECORD_TAP_FRAMES;
    replayFades[note - FIRST] = end > start ? 1 : 0;
    replayCursor++; changed = true;
  }
  for (let i = 0; i < KEY_COUNT; i++) if (replayUntil[i] != 0) active = true;
  if (!active && replayCursor == recordNotes.length) stopReplay();
  return changed;
}
function quarters(frames: i32): i32 { return <i32>Math.round(<f64>frames * <f64>recordTempo / 900); }
function beatText(value: i32): string {
  const part = value % 4;
  return (value / 4).toString() + (part == 1 ? ".25" : part == 2 ? ".5" : part == 3 ? ".75" : "");
}
function joined(values: i32[], asBeats: bool): string {
  let result = "";
  for (let i = 0; i < values.length; i++) {
    if (i > 0) result += ",";
    result += asBeats ? beatText(values[i]) : values[i].toString();
  }
  return result;
}
function diatonic(note: i32): i32 { return (note / 12) * 7 + STAFF_POSITIONS[note % 12]; }
function buildExport(): string {
  exportNotes = []; exportFingers = []; exportQuarters = [];
  const count = recordNotes.length;
  for (let i = 0; i < count;) {
    let top = i, next = i + 1;
    while (next < count && quarters(recordStarts[next] - recordStarts[i]) == 0) {
      if (recordNotes[next] > recordNotes[top]) top = next;
      next++;
    }
    const span = next < count ? quarters(recordStarts[next] - recordStarts[i])
      : recordEnds[top] > recordStarts[i] ? quarters(recordEnds[top] - recordStarts[i]) : 4;
    exportNotes.push(recordNotes[top]);
    exportQuarters.push(max(1, min(EXPORT_MAX_QUARTERS, span)));
    i = next;
  }
  // A five-finger position that shifts only when a note falls outside it.
  let anchor = diatonic(exportNotes[0]);
  for (let i = 1; i < min(5, exportNotes.length); i++) anchor = min(anchor, diatonic(exportNotes[i]));
  anchor = max(anchor, diatonic(exportNotes[0]) - 4);
  for (let i = 0; i < exportNotes.length; i++) {
    const step = diatonic(exportNotes[i]);
    if (step < anchor) anchor = step;
    else if (step > anchor + 4) anchor = step - 4;
    exportFingers.push(step - anchor + 1);
  }
  return "new Lesson(\"" + RECORDING_TITLE + "\", \"" + RECORDING_AUTHOR + "\", 1, 1, \"C major\", 4, 4, "
    + recordTempo.toString() + ",\n    [" + joined(exportNotes, false) + "],\n    [" + joined(exportFingers, false)
    + "],\n    [" + joined(exportQuarters, true) + "],\n    [], [], \"" + RECORDING_AUTHOR + "\"),";
}
export function exportRecording(): void {
  if (overlay != 0) return;
  stopRecording();
  stopReplay();
  if (recordNotes.length == 0) { say("Record a few notes first, then export them as a lesson."); return; }
  const entry = buildExport();
  const path = String.UTF8.encode("recording.lesson"), bytes = String.UTF8.encode(entry);
  dataSetString(changetype<usize>(path), path.byteLength, changetype<usize>(bytes), bytes.byteLength);
  let total = 0;
  for (let i = 0; i < exportQuarters.length; i++) total += exportQuarters[i];
  text("export-summary", exportNotes.length.toString() + " notes / " + beatText(total) + " beats at "
    + recordTempo.toString() + " BPM in 4/4 / right-hand lesson entry");
  const lines = entry.split("\n");
  let preview = "";
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    preview += (i > 0 ? "\n" : "") + (line.length > EXPORT_PREVIEW_CHARS
      ? line.substring(0, EXPORT_PREVIEW_CHARS - 3) + "..." : line);
  }
  text("export-preview", preview);
  text("export-status", "Paste it into Custom import, or add it to catalog.ls.ts.");
  showOverlay(5);
}
export function copyRecording(): void {
  if (overlay == 5) text("export-status", "Copied. Paste it into Custom import or catalog.ls.ts.");
}
export function recordingSaved(): void {
  if (overlay == 5) text("export-status", "Clipboard is unavailable here, so it was saved as swag-recording.txt.");
}
export function practiceRecording(): void {
  if (overlay != 5 || exportNotes.length == 0) return;
  const beats = new Array<f32>(exportQuarters.length);
  for (let i = 0; i < exportQuarters.length; i++) beats[i] = <f32>exportQuarters[i] / 4;
  if (view == 3) setView(0);
  mode = 0;
  installCustomLesson(new Lesson(RECORDING_TITLE, RECORDING_AUTHOR, 1, 1, "C major", 4, 4, recordTempo,
    exportNotes, exportFingers, beats, new Array<i32>(), new Array<i32>(), RECORDING_AUTHOR));
}

export function main(): void {
  for (let i = 0; i < KEY_COUNT; i++) {
    const prefix = "k" + (FIRST + i).toString() + "/";
    keyTint[i] = node(prefix + "tint"); keyLabel[i] = node(prefix + "name");
    keyFinger[i] = node(prefix + "finger"); keyShortcut[i] = node(prefix + "shortcut");
    const note = FIRST + i;
    write(keyLabel[i], note % 12 == 0 ? noteName(note) : NAMES[note % 12]);
    write(keyShortcut[i], note >= 60 && note <= 76 ? SHORTCUTS[note - 60] : "");
  }
  for (let i = 0; i < 8; i++) {
    const prefix = "note" + i.toString() + "/";
    noteRoot[i] = node("note" + i.toString()); noteBody[i] = node(prefix + "body");
    noteText[i] = node(prefix + "caption"); noteHead[i] = node(prefix + "notation");
    noteSharp[i] = node(prefix + "sharp"); noteLedger[i] = node(prefix + "ledger");
    shown[i] = -99;
  }
  for (let i = 0; i < 32; i++) mini[i] = node("mini" + i.toString());
  loadLesson(0); setView(1); settings(); drawRecorder();
}

export function onFrame(): void {
  clock++;
  if (!scrollDragging && canScrollKeyboard() && pointerDown() != 0
      && pointerX() >= scrollTrackX && pointerX() <= scrollTrackX + 1384 * scrollTrackScale
      && pointerY() >= scrollTrackY && pointerY() <= scrollTrackY + 46) {
    scrollDragging = true;
  }
  if (scrollDragging) {
    if (pointerDown() == 0 || !canScrollKeyboard()) scrollDragging = false;
    else {
      const thumbTravel = max(<f32>1, 1384 - scrollThumbWidth / scrollTrackScale);
      setScroll((pointerX() - scrollTrackX - scrollThumbWidth / 2) / (thumbTravel * scrollTrackScale) * scrollMaximum);
    }
  }
  const space = keyDown(32) != 0, escape = keyDown(27) != 0;
  if (escape && !escapeHeld && overlay != 0) closeOverlay();
  if (space && !spaceHeld && overlay == 0) togglePlay();
  spaceHeld = space; escapeHeld = escape;
  pointerNote = overlay == 0 && pointerDown() != 0 ? pointerPitch() : -1;
  for (let i = 0; i < 32; i++) {
    touchNotes[i] = overlay == 0 && touchActive[i] != 0 ? pitchAt(touchX[i], touchY[i]) : -1;
  }
  let changed = false;
  for (let i = 0; i < KEY_COUNT; i++) {
    const note = FIRST + i;
    let touched = false;
    for (let contact = 0; contact < 32; contact++) if (touchNotes[contact] == note) touched = true;
    const down = pointerNote == note || touched || (note >= 60 && note <= 76 && keyDown(KEY_CODES[note - 60]) != 0);
    if (overlay == 0 && down && keyHeld[i] == 0) {
      if (pointerNote == note) suppressClick = note;
      press(note); changed = true;
    }
    if (!down && keyHeld[i] != 0) {
      release(note); changed = true;
      if (recording) recordRelease(note);
    }
    keyHeld[i] = down ? 1 : 0;
  }
  updatePlainDisplay();
  if (replaying && stepReplay()) changed = true;
  if (recording) setAlpha(node("record-pulse"), 0.6 + <f32>Math.sin(<f64>clock * 0.12) * 0.4);
  if (pointerDown() == 0) suppressClick = -1;
  if (feedbackFrames > 0 && --feedbackFrames == 0) hint();
  if (flashFrames > 0 && --flashFrames == 0) changed = true;
  if (changed) updateKeys();
  if (playing && overlay == 0 && (mode == 1 || mode == 2) && !completed) {
    if (mode == 2 && !demoStarted) {
      sound(melody[index]); demoStarted = true;
      updateKeys();
    }
    const beat = <i32>Math.floor(starts[index] + elapsed);
    if (metronome && beat != lastBeat) {
      const bytes = String.UTF8.encode("tick");
      playSoundEx(changetype<usize>(bytes), bytes.byteLength, volume * 0.35, 0, 1, 0, 0);
    }
    lastBeat = beat;
    elapsed += <f32>tempo / 3600;
    if (elapsed >= lengths[index]) {
      const remainder = elapsed - lengths[index];
      if (mode == 1 && !currentHit) { attempts++; streak = 0; }
      if (mode == 2) release(melody[index]);
      next();
      if (!completed && index != 0) elapsed = remainder;
    }
  }
  const target: f32 = <f32>index + ((mode == 1 || mode == 2) && !completed ? elapsed / lengths[index] : 0);
  visualIndex += (min(<f32>(melody.length - 1), target) - visualIndex) * 0.19;
  if (Math.abs(visualIndex - <f32>index) < 0.001 && (mode == 0 || mode == 3)) visualIndex = <f32>index;
  drawNotes();
  setAlpha(node("cursor-glow"), 0.13 + <f32>Math.sin(<f64>clock * 0.035) * 0.06);
  const second = <i32>((starts[index] + elapsed) * 60 / <f32>tempo);
  if (second != previousSecond) { previousSecond = second; updateTime(); }
}

export function getIndex(): i32 { return index; }
export function getExpected(): i32 { return melody[index]; }
export function getScore(): i32 { return score; }
export function getHits(): i32 { return hits; }
export function getAttempts(): i32 { return attempts; }
export function getTempo(): i32 { return tempo; }
export function getMode(): i32 { return mode; }
export function getView(): i32 { return view; }
export function getPlaying(): i32 { return playing ? 1 : 0; }
export function getCompleted(): i32 { return completed ? 1 : 0; }
export function getOverlay(): i32 { return overlay; }
export function getLength(): i32 { return melody.length; }
export function getVolume(): f32 { return volume; }
export function getElapsed(): f32 { return elapsed; }
export function getLesson(): i32 { return lesson; }
export function getCatalogLength(): i32 { return CATALOG.length; }
export function getCurrentFinger(): i32 { return fingers[index]; }
export function getCurrentDuration(): f32 { return lengths[index]; }
export function getTotalBeats(): f32 { return totalBeats; }
export function note48(): void { activate(48); }
export function note49(): void { activate(49); }
export function note50(): void { activate(50); }
export function note51(): void { activate(51); }
export function note52(): void { activate(52); }
export function note53(): void { activate(53); }
export function note54(): void { activate(54); }
export function note55(): void { activate(55); }
export function note56(): void { activate(56); }
export function note57(): void { activate(57); }
export function note58(): void { activate(58); }
export function note59(): void { activate(59); }
export function note60(): void { activate(60); }
export function note61(): void { activate(61); }
export function note62(): void { activate(62); }
export function note63(): void { activate(63); }
export function note64(): void { activate(64); }
export function note65(): void { activate(65); }
export function note66(): void { activate(66); }
export function note67(): void { activate(67); }
export function note68(): void { activate(68); }
export function note69(): void { activate(69); }
export function note70(): void { activate(70); }
export function note71(): void { activate(71); }
export function note72(): void { activate(72); }
export function note73(): void { activate(73); }
export function note74(): void { activate(74); }
export function note75(): void { activate(75); }
export function note76(): void { activate(76); }
export function note77(): void { activate(77); }
export function note78(): void { activate(78); }
export function note79(): void { activate(79); }
export function note80(): void { activate(80); }
export function note81(): void { activate(81); }
export function note82(): void { activate(82); }
export function note83(): void { activate(83); }
export function note84(): void { activate(84); }
export function note85(): void { activate(85); }
export function note86(): void { activate(86); }
export function note87(): void { activate(87); }
export function note88(): void { activate(88); }
export function note89(): void { activate(89); }

export function __la_ext_action_pointerPress(_target: u32): void { pointerPress(); }
export function __la_ext_action_sheetFlow(_target: u32): void { sheetFlow(); }
export function __la_ext_action_waterfall(_target: u32): void { waterfall(); }
export function __la_ext_action_sheetOnly(_target: u32): void { sheetOnly(); }
export function __la_ext_action_plain(_target: u32): void { plain(); }
export function __la_ext_action_scrollLeft(_target: u32): void { scrollLeft(); }
export function __la_ext_action_scrollRight(_target: u32): void { scrollRight(); }
export function __la_ext_action_scrollToPointer(_target: u32): void { scrollToPointer(); }
export function __la_ext_action_tempoDown(_target: u32): void { tempoDown(); }
export function __la_ext_action_tempoUp(_target: u32): void { tempoUp(); }
export function __la_ext_action_toggleLoop(_target: u32): void { toggleLoop(); }
export function __la_ext_action_toggleSustain(_target: u32): void { toggleSustain(); }
export function __la_ext_action_cycleMode(_target: u32): void { cycleMode(); }
export function __la_ext_action_togglePlay(_target: u32): void { togglePlay(); }
export function __la_ext_action_restart(_target: u32): void { restart(); }
export function __la_ext_action_startDemo(_target: u32): void { startDemo(); }
export function __la_ext_action_retryPractice(_target: u32): void { retryPractice(); }
export function __la_ext_action_seek(_target: u32): void { seek(); }
export function __la_ext_action_closeOverlay(_target: u32): void { closeOverlay(); }
export function __la_ext_action_openLibrary(_target: u32): void { openLibrary(); }
export function __la_ext_action_libraryAll(_target: u32): void { libraryAll(); }
export function __la_ext_action_libraryExercises(_target: u32): void { libraryExercises(); }
export function __la_ext_action_libraryTraditional(_target: u32): void { libraryTraditional(); }
export function __la_ext_action_libraryClassical(_target: u32): void { libraryClassical(); }
export function __la_ext_action_libraryPrevious(_target: u32): void { libraryPrevious(); }
export function __la_ext_action_libraryNext(_target: u32): void { libraryNext(); }
export function __la_ext_action_libraryRowOne(_target: u32): void { libraryRowOne(); }
export function __la_ext_action_libraryRowTwo(_target: u32): void { libraryRowTwo(); }
export function __la_ext_action_libraryRowThree(_target: u32): void { libraryRowThree(); }
export function __la_ext_action_libraryRowFour(_target: u32): void { libraryRowFour(); }
export function __la_ext_action_openSettings(_target: u32): void { openSettings(); }
export function __la_ext_action_openHelp(_target: u32): void { openHelp(); }
export function __la_ext_action_lessonOne(_target: u32): void { lessonOne(); }
export function __la_ext_action_lessonTwo(_target: u32): void { lessonTwo(); }
export function __la_ext_action_lessonThree(_target: u32): void { lessonThree(); }
export function __la_ext_action_toggleHands(_target: u32): void { toggleHands(); }
export function __la_ext_action_toggleFingerColors(_target: u32): void { toggleFingerColors(); }
export function __la_ext_action_toggleLabels(_target: u32): void { toggleLabels(); }
export function __la_ext_action_toggleMetronome(_target: u32): void { toggleMetronome(); }
export function __la_ext_action_toggleInstructions(_target: u32): void { toggleInstructions(); }
export function __la_ext_action_volumeDown(_target: u32): void { volumeDown(); }
export function __la_ext_action_volumeUp(_target: u32): void { volumeUp(); }
export function __la_ext_action_cycleInstrument(_target: u32): void { cycleInstrument(); }
export function __la_ext_action_startRecording(_target: u32): void { startRecording(); }
export function __la_ext_action_stopRecording(_target: u32): void { stopRecording(); }
export function __la_ext_action_replayRecording(_target: u32): void { replayRecording(); }
export function __la_ext_action_stopReplay(_target: u32): void { stopReplay(); }
export function __la_ext_action_exportRecording(_target: u32): void { exportRecording(); }
export function __la_ext_action_copyRecording(_target: u32): void { copyRecording(); }
export function __la_ext_action_practiceRecording(_target: u32): void { practiceRecording(); }
export function __la_ext_action_note48(_target: u32): void { activate(48); }
export function __la_ext_action_note49(_target: u32): void { activate(49); }
export function __la_ext_action_note50(_target: u32): void { activate(50); }
export function __la_ext_action_note51(_target: u32): void { activate(51); }
export function __la_ext_action_note52(_target: u32): void { activate(52); }
export function __la_ext_action_note53(_target: u32): void { activate(53); }
export function __la_ext_action_note54(_target: u32): void { activate(54); }
export function __la_ext_action_note55(_target: u32): void { activate(55); }
export function __la_ext_action_note56(_target: u32): void { activate(56); }
export function __la_ext_action_note57(_target: u32): void { activate(57); }
export function __la_ext_action_note58(_target: u32): void { activate(58); }
export function __la_ext_action_note59(_target: u32): void { activate(59); }
export function __la_ext_action_note60(_target: u32): void { activate(60); }
export function __la_ext_action_note61(_target: u32): void { activate(61); }
export function __la_ext_action_note62(_target: u32): void { activate(62); }
export function __la_ext_action_note63(_target: u32): void { activate(63); }
export function __la_ext_action_note64(_target: u32): void { activate(64); }
export function __la_ext_action_note65(_target: u32): void { activate(65); }
export function __la_ext_action_note66(_target: u32): void { activate(66); }
export function __la_ext_action_note67(_target: u32): void { activate(67); }
export function __la_ext_action_note68(_target: u32): void { activate(68); }
export function __la_ext_action_note69(_target: u32): void { activate(69); }
export function __la_ext_action_note70(_target: u32): void { activate(70); }
export function __la_ext_action_note71(_target: u32): void { activate(71); }
export function __la_ext_action_note72(_target: u32): void { activate(72); }
export function __la_ext_action_note73(_target: u32): void { activate(73); }
export function __la_ext_action_note74(_target: u32): void { activate(74); }
export function __la_ext_action_note75(_target: u32): void { activate(75); }
export function __la_ext_action_note76(_target: u32): void { activate(76); }
export function __la_ext_action_note77(_target: u32): void { activate(77); }
export function __la_ext_action_note78(_target: u32): void { activate(78); }
export function __la_ext_action_note79(_target: u32): void { activate(79); }
export function __la_ext_action_note80(_target: u32): void { activate(80); }
export function __la_ext_action_note81(_target: u32): void { activate(81); }
export function __la_ext_action_note82(_target: u32): void { activate(82); }
export function __la_ext_action_note83(_target: u32): void { activate(83); }
export function __la_ext_action_note84(_target: u32): void { activate(84); }
export function __la_ext_action_note85(_target: u32): void { activate(85); }
export function __la_ext_action_note86(_target: u32): void { activate(86); }
export function __la_ext_action_note87(_target: u32): void { activate(87); }
export function __la_ext_action_note88(_target: u32): void { activate(88); }
export function __la_ext_action_note89(_target: u32): void { activate(89); }
