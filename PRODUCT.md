# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users
Raef, 5, plays on his own on an Android phone or tablet, getting ready for his first year of kindergarten (Tahun Pertama Tadika). He is a pre-reader to early reader: he recognises letters and syllables, not long text. His parent (Raf) checks progress and the parent report, and tunes content.

## Product Purpose
"Raef's Adventure Backpack": learning through play in Bahasa Melayu, English and basic Chinese (plus Jawi), numbers, money, clock, colours and shapes, geography (Malaysia states, Southeast Asia, world, planets) and worksheet-style diagnostic tests. Success: Raef wants to come back, finishes 12-question games without help, and earns stars.

## Positioning
Built around one real child: Raef's own caricature is the guide, the map is a real road trip from Setia Eco Garden through Johor, Melaka and Negeri Sembilan to Kuala Lumpur, and question types mirror the Malaysian "Ujian Diagnostik Tahun 1" worksheets parents already know.

## Operating Context
Short sessions on a phone (portrait) or tablet (landscape), held by small hands, often with sound on. Sideloaded APK. Each place on the map has 6+ games; stars unlock the next place; winning a place gives a pick of 1 of 3 gifts that Raef then wears in his Collection scene.

## Capabilities and Constraints
- Flutter app; content is data (JSON packs in assets/content) so questions are added without code. Templates: pick, pick_many, build_word, match, map, test.
- 12 questions per game and per test. Stars: games 3★ ≤3 wrong, 2★ ≤6; tests 3★ 8+/12 first try, 2★ 4–7.
- Answers are always multiple choice: never a blank field to type into.
- Every instruction can be heard (TTS in ms/en/zh); Chinese items have pictures and sound.
- Offline; no accounts, no ads, no purchases.

## Brand Commitments
- Raef's caricature: dino backpack, crocs, black T-shirt with a yellow star "R". No third-party logos or trademarks (Batman and Superman marks were removed).
- Names stay plain and simple, never dramatic ("Botol Air", not "Botol Air Angkasa").
- Gift and worn-item art comes from Raf's own pictures.
- Fredoka typeface; bright, friendly sky/grass world.

## Evidence on Hand
Raef caricature and celebrate art (assets/images), Raf's gift sheet and worn-item cut-outs (assets/images/gifts), real flags and maps (assets/flags, assets/maps), worksheet-derived question packs. No testimonials or user research beyond Raf's direct feedback.

## Product Principles
1. A five-year-old can use every screen without reading: pictures, sound and big obvious targets carry the meaning.
2. Every tap target fits a small finger; nothing important is tiny or crowded.
3. Pictures must always be visible and stand out from their background.
4. Rewards feel special but never get in the way of the next game.
5. Content grows as data; the UI stays consistent across templates.

## Accessibility & Inclusion
Young child: touch targets well above 48dp, high contrast, short words, audio for all prompts, no time pressure.
