-- The words, chosen by hand, in small sets. A word that starts with '-' is an ending: it joins the word before it.
local function w(s) local t = {}; for x in s:gmatch('%S+') do t[#t + 1] = x end return t end
return {
  { 'Weather', w'rain sun wind cloud snow fog thunder frost drizzle breeze sky puddle storm mist rainbow grey warm cold bright umbrella ice sudden dry gust' },
  { 'Kitchen', w'bread butter honey spoon kettle salt sugar tea apple plum cake crumb jar pepper soup lemon onion table cup warm toast steam pie hungry cinnamon' },
  { 'Night', w'moon star dark sleep dream owl lamp shadow candle midnight pillow quiet velvet silver hush blanket window late wander glow moth deep yawn lullaby' },
  { 'Sea', w'wave salt shell boat tide gull sand harbour pebble deep blue anchor drift island whale fish shore sail foam rope lighthouse horizon swim net' },
  { 'Garden', w'leaf seed bee rose moss root bird green grass bloom robin ladder nettle petal worm fern apple gate mud thistle climb ripe wild snail' },
  { 'Home', w'door chair stairs key clock letter sock garden book room mirror wool button dust cat dog chimney shelf corner roof piano rug slipper drawer' },
  { 'Feelings', w'love hope brave shy tender glad lonely wild calm curious soft heavy light gentle sorry merry tired joy secret kind small ache laughter wonder' },
  { 'Doing', w'sing walk dance carry wait whisper mend open fall hold run linger listen fold find knock grow hum turn remember forget gather keep stay begin' },
  { 'Small words', w'the a and of in to my your is was we you I he she it they are be with under over like not no yes but so if when where then all some this that for from by at on up down out our her his me us who how as or can will do have too very again never always' },
  { 'Endings', w'-s -ing -ed -y -ly -er -est -less -ful -ness -ish' },
}
