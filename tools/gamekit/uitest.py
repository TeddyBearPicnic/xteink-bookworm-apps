"""What the tests of the ui.lua apps share: a stand-in for the folder on the card, the keyboard, codes and the clock."""
import os, sys
from harness import Game
import render
STUB = r'''
files, typed, alive = {}, {}, 0
ctx.storage.remove = function(self, n) store[n] = nil return true end
ctx.files = { path = '/AppFiles/app',
  list = function() local t = {} for k in pairs(files) do t[#t + 1] = { name = k, size = #files[k] } end return t end,
  exists = function(s, n) return files[n] ~= nil end, read = function(s, n, o, l) o = o or 0 return files[n] and files[n]:sub(o + 1, o + (l or #files[n])) end,
  write = function(s, n, d) files[n] = d return true end, remove = function(s, n) files[n] = nil return true end }
ctx.input.text = function(self, o, fn) local t = table.remove(typed, 1); asked = o.title; if t == nil then error('nothing to type for ' .. tostring(o.title)) end fn(ctx, t) end
ctx.input.edit = function(self, o) local t = table.remove(typed, 1); asked = 'edit'; if t == nil then error('nothing to write') end o.on_change(ctx, t); return { close = function() return t end } end
ctx.qr = { encode = function(self, s) qrtext = s; alive = alive + 1; return { width = 33, height = 33, key = QRKEY or 'qr', release = function() alive = alive - 1 end } end }
ctx.device = { keep_awake = function(self, ms) awake = ms end }
ctx.set_tick = function(self, ms) ticking = ms end
NOW = { valid = true, year = 2026, month = 12, day = 25, hour = 10, minute = 5, second = 7, local_sec = 1798106707 }
ctx.clock.now = function() return NOW end
'''


class App(Game):
    def __init__(self, here, before=None, files=None):
        def b(g):
            render.before(g) if before else None
            g.L.execute(STUB)
            for k, v in (files or {}).items(): g.L.globals().files[k] = v
            if before: before(g)
        super().__init__(here, before_load=b)

    def tap(self, x, y): self.draw(); super().tap(x, y)          # the reader always draws between taps

    def type(self, *words):
        for w in words: self.L.globals().typed[len(self.L.globals().typed) + 1] = w

    def file(self, name): return self.L.globals().files[name]

    def stroke(self, pts):
        self.draw()
        f = self.L.eval("function(ph, x, y) return on_input(ctx, { type = 'pointer', phase = ph, x = x, y = y, gesture = ph == 'up' and 'swipe_left' or nil }) end")
        f('down', *pts[0]); [f('move', *p) for p in pts[1:]]; f('up', *pts[-1])

    def hold_texts(self): return ' | '.join(self.texts())

    def check(self):
        n = self.commands(); assert n < 1000, n
        t = self.texts(); assert not any('ERR' in x for x in t), t
        for v in self.draw(): assert int(v.x) >= -2 and int(v.y) >= 0, (str(v.s), int(v.x), int(v.y))
        back = any((int(c.x), int(c.y), int(c.r)) == (32, 36, 20) for c in self.g.circles.values())
        if back:                                              # nothing under the Back button, nothing across the header's line
            for v in self.g.drawn.values():
                assert not (int(v.x) < 54 and int(v.y) < 58), ('under the Back button', str(v.s))
                assert not 54 < int(v.y) < 68, ('across the line', str(v.s))
        return t
