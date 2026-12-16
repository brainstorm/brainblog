+++
title = "Jackie's music box"
date = 2023-12-22
updated = 2026-10-21
slug = "jackies-music-box"

[taxonomies]
tags = ["musicbox", "repair", "nostalgia", "manufacturing", "computer vision", "rust", "reversing"]
+++

<img src="/brainstorm/images/2023/12/musicbox-img_3458.jpg" alt="Music box governor mechanism" width="400">
<img src="/brainstorm/images/2023/12/musicbox-img_3461.jpg" alt="Cleaning old crusty oil and realizing that the spring is FUBAR" width="400">
<img src="/brainstorm/images/2023/12/musicbox-img_3463.jpg" alt="Drum number reference, nowhere to be found" width="400">
<img src="/brainstorm/images/2023/12/musicbox-img_3471.jpg" alt="The pinned cylinder, standing on its gear" width="400">

Jackie hasn't heard the tunes of her music box since she was a child. There ought to be a way to recover the secret song and the memories it locks inside!

# Damage inspection

Do "comb", "cylinder" or "governor" terms sound familiar to you? If not, [here's how music boxes work in a nutshell][musicbox_nutshell].

Unfortunately the box has been [overwound][overwound] and [suffered a so-called "run"][mbsi_repair]. As described by MBSI (Music Box Society International):

> If an antique music box has suffered a run (when the governor controlling the unwinding of the spring motor disengages, allowing the cylinder to spin rapidly and violently), as evidenced by broken comb teeth or bent cylinder pins (...)

Here's Jackie's music box mech drama play in 3 acts:

1. Hardened oil keeping every cog from moving: Our patient is dying from cholesterol and blood clots in its vessels.
2. The broken loading spring (energy of the box) is the heart attack.
3. A rare 19-note destroyed comb by a bad "run": the sad vanishing of its very soul.

Oh well it's a machine after all, no need to shed a tear. Can we re-design and fabricate brand new parts to repair it all?

# Manufacturing options

Cost-effective manufacturing chinese shops like [JLC CNC][jlc_cnc] do not offer (tempered) stainless steel as materials, only aluminum. On top of that, even if they did provide steel, the number of iterations needed until finding the right tune would easily break the budget for this project... [same goes for metal SLM][jlc_slm] although it would be fun to try this process out?

Next possible solution would be [waterjet cutting][waterjet] a steel ruler. Luckily this machine is available at my local [hackerspace in Melbourne, CCHS][cchs] which has the capability, thanks to one of the members building such a machine from scratch and handling impressive specs for a DIY machine:

> Width of cut of 0.9 to 1.05mm depending on a few parameters

Comb replacements are especially hard since the comb has 19 notes, which is unusual since most mass-manufactured music boxes have 18, 30 or even 72 notes... plus [they are surprisingly non-trivial to build and tune (see "Making a new comb" article, page 10)][mbsi_new_comb].

We are running out of time to get this done, what if we take pictures of the cylinder and reverse engineer the secret song by virtually plucking the notes?

# Optical approach

The drum has a number, 3350, engraved on its side (see header photo)... but it's not listed in any of the [two major music box manufacturers][musicboxman_tunes], Sankyo and Reuge.

We could get hacky by mounting a [linear camera sensor][tcd1304] in front of the cylinder and scanning it line by line (doh linear sensor).

That would flatten the representation music-encoding drum, translating the problem into a much easier to interpret flat music sheet. The downside of this approach is that it requires shipping time (which I don't want to wait for) and disassembling the box.

So, are there alternatives that involve using a regular 2D camera? My smartphone?

I begin taking a few pictures of the cylinder, taking care of getting uniform illumination, to capture the surface features and avoid reflections. Thereafter, I "threshold" ([jargon for turn it to a black and white picture][gimp_threshold]) and fit to a grid as shown in the black and white header picture.

Done? Shall we leave the rest of the work to the computer? Well, no sane [computer vision software][computer_vision] can parse my janky manual collage without non trivial manual tuning and code adaptations. As an example about what we are against here, if you thought that [unwinding a cylinder picture into a flat representation was a computationally easy feat, ask the experts and think again][unwrap_cylinder].

Anyhow, time's up and there's plenty of life to live out there. Shall we wrap this adventure up... or shall we?

# Simple solution

After learning about this rather niche and marvelous engineering corner of the world I'm grateful to you, Jackie, for inciting this unsuspected joy ride.

Regarding the secret music challenge: after almost admitting defeat, a fading label gave the clues that very easily unlocked the secret:

> Ein Vöglein wollte Hochzeit halten -- Made in Switzerland

So, [that is a mystery solved][liederarchiv_vogelhochzeit] my over-tech-invested Watson! Not all nails require the computational almighty hammer ;)

# Update (October 2026): ...or shall we?

Turns out the almighty hammer kept nagging me from the toolbox for almost three years. The label tells you the **name** of the song. It does not tell you **Jackie's arrangement** of it: which notes the comb had, what the bass does, whether there's an intro or a coda... and that's exactly what you'd need to cut a replacement comb on that waterjet.

So I dusted off the 23 smartphone pictures and wrote [a small Rust program][cylinder_reader] that reads the pins optically and spits out MIDI and WAV files. Here's what happened, including the parts where it went spectacularly wrong.

## Finding the cylinder (and its pins)

First surprise: the shadow behind the cylinder is **exactly the same colour as the brass**, so the obvious "segment the gold thing" approach is dead on arrival. Brightness changes work better: both silhouette edges are dark-to-bright transitions, and a per-row median of the vertical gradient ignores the pins and finds the edges.

Second surprise, once I looked closely at full resolution: these are not round wire pins like in the YouTube explainers. They are **punched tabs**, a little rectangle of brass lanced from the tube and bent up, leaving a dark pocket next to a bright tab:

<img src="/brainstorm/images/2026/10/musicbox-pin-tabs.jpg" alt="Close-up of the cylinder surface: each pin is a bent-up brass tab next to a dark rectangular hole. Three of them form a diagonal staircase." width="700">

Those dark pockets are what the detector looks for. Here's one of the photos with everything it found (blue: dark pixels, green crosses: candidate pins, red: silhouette and axis):

<img src="/brainstorm/images/2026/10/musicbox-detections.jpg" alt="Debug overlay of one photo with detected pin pockets" width="700">

Notice the pins sticking out of the silhouette at the top and bottom edges: they turned out to be a handy independent check later on.

## Stitching a turn without a turntable

I took the pictures by hand, rotating the cylinder roughly 30° between shots. No turntable, no encoder, no fiducials. So how do you know how much it turned between pictures? **The pins themselves are the fiducials**: for every pair of photos, find the rotation that superimposes the most pins, then solve for all the angles at once.

Two neat sanity checks came for free:

* **Loop closure**: going around the cylinder, the photo-to-photo rotations must add up to 360°. That pinned down the camera perspective (cylinder radius / camera distance ≈ 0.05) without any calibration target.
* **EXIF timestamps**: the solver never looked at them, yet sorting by time gives a perfectly monotonic rotation, ~653° (1.8 turns) in 73 seconds. Two photos taken **0.18 s apart** came out **0.1° apart**. Nice.

Unrolling the cylinder then gives a flat "piano roll" of pins, where the tooth columns pop out as evenly spaced lines: 0.093 cylinder diameters apart, which over the pinned length gives... **19-20 columns, matching the 19-note comb**. Good sign!

<img src="/brainstorm/images/2026/10/musicbox-unrolled-map.png" alt="Unrolled pin map: angle horizontally, axial position (tooth column) vertically" width="700">

## First attempt: confident gibberish

With a plain C-major comb assumed (one tooth per scale note, like a toy music box), the program happily produced MIDI and WAV files. It sounded like... a music box. Just not *this* music box:

<img src="/brainstorm/images/2026/10/musicbox-first-attempt.png" alt="Sheet music: the reference melody on top, the first optical transcription below, which looks nothing alike" width="700">

Since I'm not a big fan of "it sounds about right to me" as a validation method, I compared it against the reference in two ways:

* **Spectrograms/chromagrams** of real recordings of the song ([Liederprojekt][liederprojekt] has a sung version and a sing-along) against the synthesized cylinder, aligned with dynamic time warping, across all keys and tempos.
* **Note by note** against the score: for every possible start, tempo, direction and comb orientation, count how many melody notes land on a pin.

Both said: **chance level**. And to make sure the test wasn't just blind, I simulated fake cylinders that *do* contain the melody, degraded with the same measurement errors, missing pins and random extra pins. The test found the melody in all of them. So the problem was in my reading of the cylinder, not in the test.

## The comb is the key (literally)

So I went back to music box mechanics:

* The tooth gets lifted by the pin and sounds when it slips off. That delay is **the same for every tooth**, so it shifts the whole tune but changes nothing.
* The comb is **one straight line**, so notes meant to sound together must sit at exactly the same angle on the cylinder.

The second point was the clue: my pin map had **fewer** simultaneous pins than random noise would. Instead, it was full of little **diagonal staircases**: 3-4 pins on neighbouring teeth, a few degrees apart. You can actually see one in the close-up above. There were 5 staircases of 3+ pins, against 0.4 expected by chance.

That's a **mandolin comb**! Swiss boxes play repeated notes (and that tremolo effect) by tuning **several neighbouring teeth to the same pitch** and plucking them in quick succession. So the 19 teeth are not 19 different notes, and the song has three notes repeated three times in a row (`A A A`, `D D D`, `E E E`)...

Modelling the comb as blocks of identically tuned teeth, rising in pitch, the fit snaps into place with a single layout:

| Teeth (from the gear) | 0-4 | 5 | 6-8 | 9-11 | 12-13 | 14-15 | 16-18 |
|---|---|---|---|---|---|---|---|
| Pitch | bass: A2 D3 F#3 A3 D4 | C#5 | D5 | E5 | F#5 | G5 | A5 |

The three repeated notes get three teeth each, the bass teeth play on the downbeats, and one cylinder turn holds the 8-bar verse followed by a short coda (100 sixteenth notes per turn).

## A photo one tooth off

Lining up the photos by hand, a few still looked messy: one photo was full of pins that no other photo agreed with. Digging in, **IMG_3487 and IMG_3476 had both slipped by exactly one tooth column** along the axis. The comb lattice is regular, so a photo that is one whole tooth off still "fits" the lattice... and since two photos made the same mistake, they happily confirmed each other's ghost pins. Classic.

The fix: after the first solve, re-place every photo against the map built from **all the other photos**, searching a few tooth columns and ±40° around. Three photos moved, and their agreement with the rest went from 6, 7 and 4 matching pins to 17, 16 and 10.

Here's a contact sheet of the final detections, numbered so that the same pin keeps its number in every photo (green: plays a song note, blue: bass, cyan: coda, orange: extra notes):

<img src="/brainstorm/images/2026/10/musicbox-pin-sheet.jpg" alt="Four photos of the cylinder with every detected pin boxed and labelled" width="700">

## The secret song, as pinned

And here it is. Top: the song as published. Middle and bottom: what the cylinder plays, read optically from 23 smartphone pictures:

<img src="/brainstorm/images/2026/10/musicbox-song-vs-cylinder.png" alt="Three-staff score: reference melody, cylinder melody teeth and cylinder bass teeth. All 33 melody notes coincide." width="700">

**All 33 notes of the melody land on exactly the right sixteenth**, plus 2 extra notes during the verse (one quick E and a D harmonizing the F#), the bass on the downbeats, and a coda the label definitely didn't tell us about.

<audio controls src="/brainstorm/images/2026/10/musicbox-cylinder.mp3"></audio>

([MIDI file here][musicbox_midi], if you'd like to hear it with a nicer music box patch than my synthesized "plucked steel tooth".)

Since I fitted the comb tuning *using* the song, I owe you some honesty about circular reasoning. Two checks keep it in line:

* **Relabelled melodies**: keep the song's rhythm and repeats, but swap which pitch is which. They fit far worse (22 ± 3 out of 33, none of 95 reaching the real one).
* **Cross-validation**: fit the comb on one half of the song, then predict the other half without touching anything. 12.5/17 and 10/16 held-out notes hit, against roughly half that for relabelled melodies.

The pitches of the five bass teeth are an educated guess (the D-major chord tones that best fit the harmony where they play); everything else is pinned down by the melody.

## So, was the hammer needed?

For the song's **name**? Nope, the label still wins that one ;)

For **Jackie's version** of it? Yes: the 19-tooth comb tuning above, with its duplicated teeth, is exactly the spec needed to waterjet a replacement comb at CCHS. And that, my over-tech-invested Watson, is the next chapter.

[musicbox_nutshell]: https://youtu.be/COty6_oDEkk
[overwound]: https://www.ifixit.com/Guide/How+to+Fix+an+Overwound+Music+Box/142844
[mbsi_repair]: https://mbsi.org/repairing-automatic-musical-instruments/
[jlc_cnc]: https://jlc3dp.com/cnc-machining
[jlc_slm]: https://jlcpcb.com/help/article/375-What-is-SLM-3D-Printing
[waterjet]: https://en.wikipedia.org/wiki/Water_jet_cutter
[cchs]: https://www.hackmelbourne.org/
[mbsi_new_comb]: https://mbsi.org/wp-content/uploads/2015/08/2014-march-april-final.pdf
[musicboxman_tunes]: https://www.themusicboxman.com/tune/
[tcd1304]: https://tcd1304.wordpress.com/
[gimp_threshold]: https://docs.gimp.org/en/gimp-tool-threshold.html
[computer_vision]: https://en.wikipedia.org/wiki/Computer_vision
[unwrap_cylinder]: https://forum.image.sc/t/existing-plugin-for-unwrapping-a-roughly-cylindrical-shape-on-2d-plane/3612/11
[liederarchiv_vogelhochzeit]: https://www.lieder-archiv.de/die_vogelhochzeit-notenblatt_100064.html
[liederprojekt]: https://www.liederprojekt.org/lied30311-Ein_Vogel_wollte_Hochzeit_machen.html
[cylinder_reader]: https://github.com/brainstorm/cylinder-reader
[musicbox_midi]: /brainstorm/images/2026/10/musicbox-cylinder.mid
