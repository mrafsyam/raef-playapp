"""Writes the Baca Buku story books (assets/content/books/<id>.json), adds them to
index.json, and writes Raf's picture list (docs/BOOK_PICTURES.md).

Each page: (Malay text, English text with · between syllables, picture to draw).
The plain English text is the syllable text with the · removed.

Run from the repo root:  python3 tools/gen_books.py
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOOKS_DIR = os.path.join(ROOT, 'assets', 'content', 'books')

# Characters, so every picture shows them the same way.
CAST = """- **Raef**: Raf's son as in the other books (dino backpack, crocs). Draw him in clothes that suit each place.
- **Papa**: Raef's father, in every book.
- **Nenek & Atuk** (Grandma & Grandpa, Melaka book), **Oyen** (Nenek's orange house cat).
- **Sepupu** (Raef's cousins, Cyberjaya book): two children, one a bit older, one about Raef's age, plus their Mak Cik (aunt).
- **Camp Hutan Challenge Junior** (kemhutan book): Raef in a camp T-shirt, shorts and his crocs, with a team of 4-5 friends his age (boys and girls) and two friendly Jurulatih (trainers) in green camp shirts and caps. Papa is not in this book."""

# Books whose pictures are done. Any other book gets "ready": false and stays off the
# shelf (the app skips it) until its pictures come in. Add the id here when they do.
READY = {'pasaraya', 'kolam', 'pantai', 'pasarmalam', 'pasarbasah', 'motosikal', 'cyberjaya', 'genting', 'berkhemah', 'melaka', 'kemhutan'}

BOOKS = [
    # ---------------- Level 1 (Mudah) ----------------
    dict(id='pasaraya', level=1,
         title=('Raef ke Pasar Raya', 'Raef at the Supermarket'),
         cover='Raef pushing a small trolley full of food down a bright supermarket aisle, Papa beside him, shelves of colourful goods.',
         pages=[
             ('Raef dan Papa pergi ke pasar raya.', 'Ra·ef and Pa·pa go to the su·per·mar·ket.',
              'Outside a big supermarket with glass doors. Raef holds Papa\'s hand as they walk in.'),
             ('Raef tolak troli.', 'Ra·ef push·es the trol·ley.',
              'Inside the supermarket. Raef pushes a trolley (child-size or Papa helping), smiling.'),
             ('Raef ambil epal merah.', 'Ra·ef takes red ap·ples.',
              'Fruit section. Raef reaches into a pile of shiny red apples, bananas and oranges nearby.'),
             ('Papa beli sayur dan ikan.', 'Pa·pa buys veg·e·ta·bles and fish.',
              'Papa puts vegetables (carrots, broccoli) in the trolley; a chilled fish counter behind him.'),
             ('Raef ambil susu dan roti.', 'Ra·ef takes milk and bread.',
              'Raef holds a carton of milk and a loaf of bread near the dairy and bread shelves.'),
             ('"Papa, boleh beli biskut?"', '"Pa·pa, can we buy bis·cuits?"',
              'Biscuit aisle. Raef holds up a box of biscuits and looks up at Papa with hopeful eyes.'),
             ('Papa kata, "Boleh, satu sahaja."', 'Pa·pa says, "Yes, just one."',
              'Papa smiles and holds up one finger. Raef happily hugs one biscuit box.'),
             ('Mereka beratur di kaunter.', 'They line up at the coun·ter.',
              'Checkout counter with a short queue. Raef and Papa wait their turn with the trolley.'),
             ('Raef bantu Papa bayar.', 'Ra·ef helps Pa·pa pay.',
              'At the counter. The cashier scans items; Raef hands over the money or card to the cashier.'),
             ('Raef bawa beg pulang. Terima kasih, Raef!', 'Ra·ef car·ries the bag home. Thank you, Ra·ef!',
              'Car park outside. Raef proudly carries a small shopping bag; Papa carries the big bags.'),
         ],
         questions=[
             ('Raef ambil buah apa?', 'What fruit did Raef take?', 3,
              [('🍌', 'pisang', 'banana'), ('🍎', 'epal', 'apple'), ('🍇', 'anggur', 'grapes')], 1),
             ('Raef tolak apa?', 'What does Raef push?', 2,
              [('🛒', 'troli', 'trolley'), ('🚲', 'basikal', 'bicycle'), ('🛴', 'skuter', 'scooter')], 0),
             ('Papa benarkan Raef beli apa?', 'What can Raef buy?', 7,
              [('🍦', 'aiskrim', 'ice cream'), ('🍬', 'gula-gula', 'sweets'), ('🍪', 'biskut', 'biscuits')], 2),
         ]),
    dict(id='kolam', level=1,
         title=('Raef Pergi Berenang', 'Raef Goes Swimming'),
         cover='Raef in the swimming pool with armbands and goggles, splashing and laughing, Papa next to him in the water.',
         pages=[
             ('Hari ini Raef pergi ke kolam renang.', 'To·day Ra·ef goes to the swim·ming pool.',
              'A sunny outdoor swimming pool with blue water and lane ropes. Raef and Papa arrive with a swim bag.'),
             ('Raef pakai baju renang dan cermin mata renang.', 'Ra·ef puts on his swim·suit and gog·gles.',
              'Changing area. Raef in his swimsuit, pulling goggles over his eyes.'),
             ('Papa pakaikan pelampung di tangan Raef.', 'Pa·pa puts arm·bands on Ra·ef\'s arms.',
              'Papa kneels and slides orange armbands onto Raef\'s arms by the pool edge.'),
             ('Raef masuk air perlahan-lahan. Sejuknya!', 'Ra·ef gets in the wa·ter slow·ly. So cold!',
              'Raef steps down the pool ladder into the water, shoulders up, making a "brrr, cold!" face.'),
             ('Raef tendang kaki. Splash, splash!', 'Ra·ef kicks his legs. Splash, splash!',
              'Raef holds the pool edge (or a kickboard) and kicks, big splashes of water.'),
             ('Papa pegang Raef. Raef terapung!', 'Pa·pa holds Ra·ef. Ra·ef floats!',
              'Papa holds Raef under his tummy; Raef floats flat on the water, arms out, proud.'),
             ('Raef tiup buih dalam air. Blub, blub!', 'Ra·ef blows bub·bles in the wa·ter. Blub, blub!',
              'Raef with his face half in the water, lots of bubbles coming up.'),
             ('Raef main gelongsor air. Wiii!', 'Ra·ef goes down the wa·ter slide. Wheee!',
              'A small kids\' water slide into the shallow pool. Raef slides down with arms up, Papa waiting below.'),
             ('Raef lap badan dengan tuala.', 'Ra·ef dries off with a tow·el.',
              'Poolside. Raef wrapped in a big towel (dino pattern would be fun), hair wet.'),
             ('Raef lapar. Jom makan!', 'Ra·ef is hun·gry. Let\'s eat!',
              'Raef and Papa at a poolside table, eating sandwiches/nasi lemak; Raef rubbing his tummy.'),
         ],
         questions=[
             ('Papa pakaikan apa di tangan Raef?', 'What does Papa put on Raef\'s arms?', 3,
              [('⌚', 'jam', 'watch'), ('🧤', 'sarung tangan', 'gloves'), ('🛟', 'pelampung', 'armbands')], 2),
             ('Air kolam rasa macam mana?', 'How does the pool water feel?', 4,
              [('🥶', 'sejuk', 'cold'), ('🔥', 'panas', 'hot'), ('🍯', 'melekit', 'sticky')], 0),
             ('Raef tiup apa dalam air?', 'What does Raef blow in the water?', 7,
              [('🎈', 'belon', 'balloon'), ('🫧', 'buih', 'bubbles'), ('🕯️', 'lilin', 'candle')], 1),
         ]),
    dict(id='pantai', level=1,
         title=('Raef ke Pantai', 'Raef at the Beach'),
         cover='Raef next to a big sandcastle on a sunny beach, blue sea and coconut trees behind him, Papa under a beach umbrella.',
         pages=[
             ('Raef dan Papa pergi ke pantai.', 'Ra·ef and Pa·pa go to the beach.',
              'A Malaysian beach with coconut trees and blue sea. Raef runs ahead on the sand with a bucket and spade, Papa behind.'),
             ('Pasir pantai halus dan putih.', 'The sand is soft and white.',
              'Close-up: Raef sits and lets soft white sand fall through his fingers, toes in the sand.'),
             ('Raef buat istana pasir.', 'Ra·ef makes a sand·cas·tle.',
              'Raef patting a sandcastle with towers, using a bucket and spade.'),
             ('Ombak datang. Istana pasir runtuh!', 'A wave comes. The sand·cas·tle falls down!',
              'A wave washes over the sandcastle, half of it collapsing; Raef with hands on cheeks, surprised.'),
             ('Raef nampak ketam kecil. Ketam jalan mengiring!', 'Ra·ef sees a lit·tle crab. It walks side·ways!',
              'Raef crouches to watch a small crab walking sideways (little arrows to show sideways).'),
             ('Raef kutip kulit kerang.', 'Ra·ef picks up sea·shells.',
              'Raef holds out a handful of pretty seashells, more shells on the sand.'),
             ('Raef main air di tepi pantai.', 'Ra·ef plays in the wa·ter by the shore.',
              'Raef jumps over a tiny wave at the water\'s edge, splashing; Papa watching close by.'),
             ('Raef terbangkan layang-layang. Tinggi!', 'Ra·ef flies a kite. So high!',
              'Raef holds the string of a colourful kite high in the blue sky (a wau would be a nice local touch).'),
             ('Papa beli air kelapa. Sedapnya!', 'Pa·pa buys co·co·nut wa·ter. Yum·my!',
              'Raef drinks from a green coconut with a straw; a coconut seller\'s stall behind.'),
             ('Matahari terbenam. Cantiknya!', 'The sun goes down. How pret·ty!',
              'Orange and pink sunset over the sea. Raef and Papa sit on the sand from behind, watching.'),
         ],
         questions=[
             ('Raef nampak apa di pantai?', 'What did Raef see at the beach?', 5,
              [('🦀', 'ketam', 'crab'), ('🐘', 'gajah', 'elephant'), ('🐄', 'lembu', 'cow')], 0),
             ('Raef buat apa dengan pasir?', 'What did Raef make with sand?', 3,
              [('🍰', 'kek', 'cake'), ('🏰', 'istana pasir', 'sandcastle'), ('🚗', 'kereta', 'car')], 1),
             ('Papa beli air apa?', 'What drink did Papa buy?', 9,
              [('🍊', 'oren', 'orange'), ('🍉', 'tembikai', 'watermelon'), ('🥥', 'kelapa', 'coconut')], 2),
         ]),
    dict(id='pasarmalam', level=1,
         title=('Raef ke Pasar Malam', 'Raef at the Night Market'),
         cover='A busy Malaysian pasar malam at night with bright lights and stalls; Raef holding a blue balloon and Papa\'s hand.',
         pages=[
             ('Malam ini Raef pergi ke pasar malam.', 'To·night Ra·ef goes to the night mar·ket.',
              'Evening sky (dark blue). Raef and Papa walk towards a row of stalls with lights and canopies.'),
             ('Ada banyak lampu dan gerai.', 'There are ma·ny lights and stalls.',
              'Wide view of the night market: many stalls with hanging light bulbs and colourful canopies, people walking.'),
             ('Raef pegang tangan Papa.', 'Ra·ef holds Pa·pa\'s hand.',
              'Close-up: Raef holding Papa\'s hand tightly in the crowd.'),
             ('Bau sate sedap sekali!', 'The sa·tay smells so good!',
              'A satay stall with smoke rising from the grill; Raef sniffing the air with eyes closed, happy.'),
             ('Raef makan apam balik.', 'Ra·ef eats a pea·nut pan·cake.',
              'Raef takes a big bite of an apam balik (folded peanut pancake); the apam balik stall behind.'),
             ('Raef minum air tebu. Manisnya!', 'Ra·ef drinks su·gar·cane juice. So sweet!',
              'Raef sips sugarcane juice from a plastic cup/bag with a straw; sugarcane sticks at the stall.'),
             ('Raef nampak belon besar.', 'Ra·ef sees big bal·loons.',
              'A balloon seller with a big bunch of colourful balloons; Raef looking up, amazed.'),
             ('Papa belikan Raef satu belon biru.', 'Pa·pa buys Ra·ef a blue bal·loon.',
              'Raef holds the string of one blue balloon, grinning; Papa paying the seller.'),
             ('Raef mengantuk. Papa dukung Raef.', 'Ra·ef is slee·py. Pa·pa car·ries him.',
              'Papa carries a sleepy Raef on his shoulder/back; the blue balloon tied to Raef\'s wrist.'),
             ('Selamat malam, pasar malam!', 'Good night, night mar·ket!',
              'Raef asleep in the car seat hugging the balloon string; the night market lights seen through the window.'),
         ],
         questions=[
             ('Raef minum air apa?', 'What did Raef drink?', 6,
              [('☕', 'kopi', 'coffee'), ('🥤', 'air tebu', 'sugarcane juice'), ('🥛', 'susu', 'milk')], 1),
             ('Belon Raef warna apa?', 'What colour is Raef\'s balloon?', 8,
              [('🔵', 'biru', 'blue'), ('🔴', 'merah', 'red'), ('🟢', 'hijau', 'green')], 0),
             ('Apa yang baunya sedap?', 'What smells so good?', 4,
              [('🍕', 'piza', 'pizza'), ('🍦', 'aiskrim', 'ice cream'), ('🍢', 'sate', 'satay')], 2),
         ]),
    # ---------------- Level 2 (Sederhana) ----------------
    dict(id='pasarbasah', level=2,
         title=('Raef ke Pasar Basah', 'Raef at the Wet Market'),
         cover='Raef pointing at a big fish on ice at a wet market stall, Papa holding a basket, fish seller uncle smiling.',
         pages=[
             ('Pagi-pagi lagi, Papa bawa Raef ke pasar basah.', 'Ear·ly in the mor·ning, Pa·pa takes Ra·ef to the wet mar·ket.',
              'Early morning, soft light. Papa and Raef arrive at a Malaysian wet market (pasar basah) building with a basket.'),
             ('Lantai pasar basah dan licin. Raef jalan perlahan-lahan.', 'The mar·ket floor is wet and slip·pe·ry. Ra·ef walks slow·ly.',
              'Wet shiny floor with puddles. Raef tiptoes carefully, holding Papa\'s hand.'),
             ('Pak cik jual ikan. Ada ikan besar dan ikan kecil.', 'An un·cle sells fish. There are big ones and small ones.',
              'A fish stall with fish on crushed ice, one very big fish and many small ones; a friendly uncle in an apron.'),
             ('Ini udang. Udang ada misai panjang!', 'These are prawns. Prawns have long whis·kers!',
              'Close-up of a tray of prawns with long feelers; Raef pointing at them, curious.'),
             ('Ketam dalam bakul bergerak-gerak. Raef terkejut!', 'The crabs in the bas·ket move a·bout. Ra·ef jumps!',
              'A basket of live crabs (claws tied) wriggling; Raef jumps back with a surprised face.'),
             ('Itu sotong. Sotong ada banyak kaki.', 'That is a squid. A squid has ma·ny legs.',
              'A tray of squid with many legs; Raef counting the legs on his fingers.'),
             ('Papa pilih ikan kembung untuk makan tengah hari.', 'Pa·pa picks mack·er·el for lunch.',
              'Papa points at the ikan kembung (small mackerel) on ice; the uncle picks them up.'),
             ('Pak cik timbang ikan. "Satu kilo!"', 'The un·cle weighs the fish. "One ki·lo!"',
              'The uncle puts the fish on a hanging scale/weighing scale; the needle points to 1 kg.'),
             ('Papa beli sayur kangkung dan cili juga.', 'Pa·pa buys wa·ter spin·ach and chil·lies too.',
              'A vegetable stall with bundles of kangkung and red chillies; Raef carrying the kangkung.'),
             ('Di rumah, Papa masak ikan goreng. Sedapnya!', 'At home, Pa·pa cooks fried fish. De·li·cious!',
              'Home kitchen/dining table. Plate of fried fish, rice and kangkung; Raef eating happily.'),
         ],
         questions=[
             ('Apa yang ada misai panjang?', 'What has long whiskers?', 4,
              [('🐟', 'ikan', 'fish'), ('🦐', 'udang', 'prawn'), ('🦑', 'sotong', 'squid')], 1),
             ('Sotong ada banyak apa?', 'A squid has many what?', 6,
              [('🦵', 'kaki', 'legs'), ('👂', 'telinga', 'ears'), ('🪽', 'sayap', 'wings')], 0),
             ('Papa masak apa di rumah?', 'What did Papa cook at home?', 10,
              [('🍔', 'burger', 'burger'), ('🍜', 'mi sup', 'noodle soup'), ('🐟', 'ikan goreng', 'fried fish')], 2),
         ]),
    dict(id='motosikal', level=2,
         title=('Raef Naik Motosikal', 'Raef\'s Motorbike Ride'),
         cover='Raef in a helmet sitting behind Papa on a big maxi scooter, both smiling, road and trees behind.',
         pages=[
             ('Papa ada motosikal skuter yang besar.', 'Pa·pa has a big max·i scoo·ter.',
              'Papa standing proudly next to his big maxi scooter in front of the house. Raef looking at it, excited.'),
             ('"Jom naik motosikal, Raef!" kata Papa.', '"Let\'s ride, Ra·ef!" says Pa·pa.',
              'Papa holds out a small kids\' helmet to Raef; Raef jumping with joy.'),
             ('Raef pakai topi keledar. Klik! Selamat!', 'Ra·ef puts on his hel·met. Click! Safe!',
              'Close-up: Papa clicks the helmet strap under Raef\'s chin. Raef gives a thumbs up.'),
             ('Raef duduk di belakang dan peluk Papa erat-erat.', 'Ra·ef sits be·hind and hugs Pa·pa tight.',
              'Both on the scooter, both in helmets. Raef sits behind Papa and hugs him tightly.'),
             ('Vroom! Angin bertiup. Seronoknya!', 'Vroom! The wind blows. What fun!',
              'Riding on a road with trees; wind lines, Raef\'s backpack straps flapping, big smile.'),
             ('Lampu isyarat merah. Papa berhenti.', 'The traf·fic light is red. Pa·pa stops.',
              'At a junction. The traffic light is RED; Papa stops behind the line, foot down.'),
             ('Lampu hijau. Jalan!', 'The light is green. Go!',
              'Same junction, the traffic light is GREEN; the scooter moves off.'),
             ('Raef nampak kereta polis. Ninu ninu!', 'Ra·ef sees a po·lice car. Nee-naw!',
              'A Malaysian police car (blue and white, lights on top) passes by; Raef waves at it.'),
             ('Ambulans lalu dengan laju. Papa beri laluan.', 'An am·bu·lance rush·es by. Pa·pa makes way.',
              'An ambulance with flashing lights speeds past; Papa moves the scooter to the side of the road.'),
             ('Mereka sampai di rumah. "Terima kasih, Papa!"', 'They ar·rive home. "Thank you, Pa·pa!"',
              'Back home. Raef takes off his helmet and hugs Papa next to the scooter.'),
         ],
         questions=[
             ('Lampu merah, Papa buat apa?', 'The light is red. What does Papa do?', 6,
              [('💨', 'laju', 'go fast'), ('🛑', 'berhenti', 'stop'), ('😴', 'tidur', 'sleep')], 1),
             ('Raef pakai apa di kepala?', 'What does Raef wear on his head?', 3,
              [('⛑️', 'topi keledar', 'helmet'), ('👑', 'mahkota', 'crown'), ('🎀', 'reben', 'ribbon')], 0),
             ('Apa yang lalu dengan laju?', 'What rushes by?', 9,
              [('🚜', 'traktor', 'tractor'), ('🚲', 'basikal', 'bicycle'), ('🚑', 'ambulans', 'ambulance')], 2),
         ]),
    dict(id='cyberjaya', level=2,
         title=('Raef ke Rumah Sepupu', 'Raef Visits His Cousins'),
         cover='Raef and his two cousins waving in front of the Lakefront Cyberjaya apartment towers by the lake.',
         pages=[
             ('Raef dan Papa naik kereta ke Cyberjaya.', 'Ra·ef and Pa·pa drive to Cy·ber·ja·ya.',
              'Papa driving, Raef in his car seat looking out at modern Cyberjaya buildings and greenery.'),
             ('Sepupu Raef tinggal di apartmen Lakefront Cyberjaya.', 'Ra·ef\'s cou·sins live at Lake·front Cy·ber·ja·ya a·part·ments.',
              'The tall Lakefront Cyberjaya apartment towers next to the lake; the car arriving at the entrance.'),
             ('Mereka naik lif ke tingkat atas. Ting!', 'They take the lift up high. Ding!',
              'Inside a lift. Raef presses a high floor button; the floor numbers light up.'),
             ('"Raef dah sampai!" Sepupu Raef gembira.', '"Ra·ef is here!" His cou·sins are hap·py.',
              'Apartment door opens; the two cousins run out with open arms, very happy to see Raef.'),
             ('Dari tingkap, Raef nampak tasik yang besar.', 'From the win·dow, Ra·ef sees a big lake.',
              'Raef and cousins at a big window/balcony, looking down at the wide lake, trees and the city.'),
             ('Mereka turun ke taman permainan.', 'They go down to the play·ground.',
              'The apartment\'s playground: slide, swing, climbing frame; the kids running towards it.'),
             ('Raef dan sepupu main kejar-kejar.', 'Ra·ef and his cou·sins play tag.',
              'The three children chasing each other around the playground, laughing.'),
             ('Kemudian mereka berenang di kolam apartmen.', 'Then they swim in the a·part·ment pool.',
              'The apartment swimming pool with the towers behind; the kids splashing, Papa watching from the side.'),
             ('Mak cik hidang mi goreng. Semua makan bersama.', 'Aun·tie serves fried noo·dles. Ev·ery·one eats to·ge·ther.',
              'Dining table in the apartment: Mak Cik puts down a big plate of mi goreng; everyone sitting together.'),
             ('"Bye-bye! Jumpa lagi!" Raef melambai.', '"Bye-bye! See you a·gain!" Ra·ef waves.',
              'At the car in the evening. Raef waves goodbye from the car window; cousins waving back.'),
         ],
         questions=[
             ('Raef nampak apa dari tingkap?', 'What did Raef see from the window?', 5,
              [('🏜️', 'padang pasir', 'desert'), ('🏞️', 'tasik', 'lake'), ('🌋', 'gunung berapi', 'volcano')], 1),
             ('Mereka naik apa ke tingkat atas?', 'How did they go up?', 3,
              [('🚁', 'helikopter', 'helicopter'), ('🪜', 'tangga kayu', 'ladder'), ('🛗', 'lif', 'lift')], 2),
             ('Mak cik hidang apa?', 'What did Auntie serve?', 9,
              [('🍜', 'mi goreng', 'fried noodles'), ('🍣', 'sushi', 'sushi'), ('🌭', 'hot dog', 'hot dog')], 0),
         ]),
    # ---------------- Level 3 (Susah) ----------------
    dict(id='genting', level=3,
         title=('Raef ke Genting Highlands', 'Raef Goes to Genting Highlands'),
         cover='Raef in a jacket waving from a cable car gondola above misty green forest, Genting hilltop buildings in the fog behind.',
         pages=[
             ('Raef dan Papa pergi ke Genting Highlands. Genting ada di atas gunung.', 'Ra·ef and Pa·pa go to Gen·ting High·lands. Gen·ting is on top of a moun·tain.',
              'A tall green mountain with buildings on top, clouds around the peak. Raef points at it from the car.'),
             ('Jalan ke atas bengkang-bengkok. Raef nampak hutan yang hijau.', 'The road up winds round and round. Ra·ef sees the green for·est.',
              'A winding mountain road with thick green rainforest; the car going up the curves.'),
             ('Mereka naik kereta kabel Awana Skyway. Kereta kabel bergerak tinggi di atas pokok.', 'They ride the A·wa·na Sky·way ca·ble car. It glides high a·bove the trees.',
              'Cable car gondolas on a long cable over the treetops. Raef and Papa inside one gondola, Raef\'s face at the window.'),
             ('Di luar, ada kabus putih. Raef rasa macam terbang dalam awan!', 'Out·side, there is white fog. Ra·ef feels like he is fly·ing in the clouds!',
              'Inside the gondola, everything outside is white fog/cloud. Raef spreads his arms like flying, amazed.'),
             ('Di atas gunung, udara sejuk. Raef pakai baju sejuk.', 'On the moun·tain, the air is cold. Ra·ef puts on his jack·et.',
              'On top, cool and misty. Papa zips up Raef\'s warm jacket; Raef hugging himself, "brrr".'),
             ('Mereka pergi ke ladang strawberi. Raef petik strawberi yang merah.', 'They vis·it a straw·ber·ry farm. Ra·ef picks red straw·ber·ries.',
              'A strawberry farm with rows of plants under a clear roof; Raef holding a small basket, picking a red strawberry.'),
             ('Mereka pergi ke taman tema. Raef naik kereta api kecil. Chuk, chuk!', 'They go to the theme park. Ra·ef rides a lit·tle train. Choo, choo!',
              'A colourful theme park; Raef riding a small kiddie train, waving; Papa watching.'),
             ('Hujan renyai-renyai turun. Papa buka payung besar.', 'A light rain starts to fall. Pa·pa o·pens a big um·brel·la.',
              'Light drizzle and mist. Papa holds a big umbrella over himself and Raef.'),
             ('Mereka minum coklat panas. Tangan Raef jadi hangat.', 'They drink hot cho·co·late. Ra·ef\'s hands get warm.',
              'Inside a cosy cafe with a foggy window; Raef holds a mug of hot chocolate with both hands, steam rising.'),
             ('Kereta kabel bawa mereka turun. "Selamat tinggal, Genting!"', 'The ca·ble car takes them back down. "Good·bye, Gen·ting!"',
              'Cable car going down; Raef waving goodbye at the misty hilltop through the window.'),
         ],
         questions=[
             ('Mereka naik apa ke atas gunung?', 'What did they ride up the mountain?', 3,
              [('🚢', 'kapal', 'ship'), ('🚡', 'kereta kabel', 'cable car'), ('🚀', 'roket', 'rocket')], 1),
             ('Cuaca di atas gunung macam mana?', 'What is the weather like on the mountain?', 5,
              [('🥶', 'sejuk', 'cold'), ('🥵', 'panas terik', 'very hot'), ('🌪️', 'ribut', 'stormy')], 0),
             ('Raef petik buah apa?', 'What fruit did Raef pick?', 6,
              [('🍍', 'nanas', 'pineapple'), ('🥭', 'mangga', 'mango'), ('🍓', 'strawberi', 'strawberry')], 2),
         ]),
    dict(id='berkhemah', level=3,
         title=('Raef Pergi Berkhemah', 'Raef Goes Camping'),
         cover='Night camp in the jungle by a waterfall: a tent, a small campfire, a lantern on a table, Raef and Papa looking up at the stars.',
         pages=[
             ('Raef dan Papa pergi berkhemah dekat air terjun. Di sekeliling ada hutan hijau.', 'Ra·ef and Pa·pa go camp·ing near a wa·ter·fall. All a·round is green jun·gle.',
              'A jungle clearing next to a waterfall and a clear stream. Raef and Papa carrying camping bags.'),
             ('Mereka pasang khemah bersama-sama. Raef tolong pegang tiang.', 'They put up the tent to·ge·ther. Ra·ef helps hold the pole.',
              'Papa pegs the tent; Raef holds a tent pole up with both hands, serious face.'),
             ('Tiba-tiba hujan turun dengan lebat. Cepat, masuk khemah!', 'Sud·den·ly, hea·vy rain falls. Quick, in·to the tent!',
              'Heavy rain pouring down; Raef and Papa running into the tent, hands over their heads.'),
             ('Tik tik tik, bunyi hujan atas khemah. Raef dan Papa selamat dan kering.', 'Tap tap tap goes the rain on the tent. Ra·ef and Pa·pa stay safe and dry.',
              'Inside the tent, cosy with a small torch light; rain drops on the tent roof; Raef snuggled next to Papa.'),
             ('Hujan sudah berhenti. Papa susun meja dan pasang lampu.', 'The rain stops. Pa·pa sets up the ta·ble and hangs a light.',
              'After the rain, wet leaves shining. Papa unfolds a camping table and hangs a lantern; Raef holds the chairs.'),
             ('Papa nyalakan unggun api. Raef duduk jauh sedikit supaya selamat.', 'Pa·pa lights a camp·fire. Ra·ef sits a lit·tle far a·way to stay safe.',
              'Evening. A small campfire with stones around it; Raef sits on a camping chair a safe distance away.'),
             ('Mereka masak sosej dan jagung. Baunya sedap sekali!', 'They cook sau·sa·ges and corn. It smells so good!',
              'Sausages and corn on a grill over the fire; Raef sniffing happily, holding a plate.'),
             ('Papa pasang projektor dan skrin putih. Mereka tonton wayang di dalam hutan!', 'Pa·pa sets up a pro·jec·tor and a white screen. They watch a mo·vie in the jun·gle!',
              'Night. A projector on the table shines a cartoon onto a white sheet/screen between trees; Raef and Papa in a blanket watching.'),
             ('Raef baring dan pandang ke langit. Banyaknya bintang berkelip-kelip!', 'Ra·ef lies down and looks at the sky. So ma·ny twin·kling stars!',
              'Raef and Papa lying on a mat outside the tent, looking up at a sky full of stars (a shooting star would be fun).'),
             ('Esok pagi, mereka main air di air terjun. Airnya sejuk dan jernih!', 'The next mor·ning, they play at the wa·ter·fall. The wa·ter is cool and clear!',
              'Morning sun. Raef splashes in a shallow pool below the waterfall, Papa holding his hand; clear water, rocks.'),
         ],
         questions=[
             ('Apa yang turun masa mereka pasang khemah?', 'What fell while they put up the tent?', 3,
              [('🌧️', 'hujan', 'rain'), ('❄️', 'salji', 'snow'), ('🍂', 'daun', 'leaves')], 0),
             ('Mereka tonton wayang guna apa?', 'What did they use to watch a movie?', 8,
              [('📻', 'radio', 'radio'), ('📽️', 'projektor', 'projector'), ('📞', 'telefon', 'telephone')], 1),
             ('Apa yang berkelip di langit malam?', 'What twinkles in the night sky?', 9,
              [('☀️', 'matahari', 'sun'), ('🌈', 'pelangi', 'rainbow'), ('⭐', 'bintang', 'stars')], 2),
         ]),
    dict(id='melaka', level=3,
         title=('Raef ke Rumah Nenek', 'Raef Visits Grandma'),
         cover='Raef hugging Nenek in front of her Melaka house, Oyen the orange cat at their feet, Atuk\'s big motorbike parked at the side.',
         pages=[
             ('Cuti sekolah sudah tiba! Raef dan Papa naik kereta ke rumah Nenek di Melaka.', 'The school ho·li·days are here! Ra·ef and Pa·pa drive to Grand·ma\'s house in Me·la·ka.',
              'The car on the highway; a green highway sign (no readable words); Raef in the back seat, excited.'),
             ('Perjalanan jauh. Raef nyanyi lagu dalam kereta.', 'It is a long ride. Ra·ef sings songs in the car.',
              'Inside the car: Raef singing with music notes in the air; Papa smiling while driving.'),
             ('Nenek tunggu di depan rumah. Nenek peluk dan cium Raef.', 'Grand·ma waits in front of the house. She hugs and kiss·es Ra·ef.',
              'A traditional Melaka house (stairs at the front, colourful tiles). Nenek in baju kurung and tudung hugs Raef.'),
             ('"Meow!" Kucing Nenek datang. Namanya Oyen.', '"Me·ow!" Grand·ma\'s cat comes o·ver. Its name is O·yen.',
              'Oyen, a fluffy orange cat, walks up to Raef with its tail up.'),
             ('Raef usap bulu Oyen perlahan-lahan. Oyen suka dan berdengkur.', 'Ra·ef strokes O·yen gent·ly. O·yen likes it and purrs.',
              'Raef sits on the floor gently stroking Oyen; Oyen with eyes closed, happy ("purr").'),
             ('Atuk tunjuk motosikal besarnya. Motosikal Atuk berkilat!', 'Grand·pa shows his big mo·tor·bike. Grand·pa\'s bike is so shi·ny!',
              'Atuk (in kopiah/songkok) proudly next to his big shiny motorbike (no brand logos); Raef staring, amazed.'),
             ('Raef duduk atas motosikal Atuk. Atuk kata, "Bila besar nanti, kita naik sama-sama."', 'Ra·ef sits on Grand·pa\'s bike. Grand·pa says, "When you are big·ger, we will ride to·ge·ther."',
              'The bike is parked with the engine off; Raef sits on it holding the handles, Atuk standing beside him smiling.'),
             ('Nenek masak asam pedas dan cucur udang. Semua makan bersama-sama.', 'Grand·ma cooks a·sam pe·das and prawn frit·ters. Ev·ery·one eats to·ge·ther.',
              'Family meal at the table: a pot of asam pedas, a plate of cucur udang; Nenek, Atuk, Papa and Raef eating.'),
             ('Petang itu, mereka naik beca berhias. Beca itu ada lampu berwarna-warni!', 'That eve·ning, they ride a dec·o·rat·ed tri·shaw. The tri·shaw has col·our·ful lights!',
              'Evening in Melaka town (red Stadthuys-style buildings). A trishaw decorated with flowers and colourful lights; Raef and Papa riding in it.'),
             ('Malam itu, Raef tidur di sebelah Oyen. "Selamat malam, Nenek dan Atuk!"', 'That night, Ra·ef sleeps next to O·yen. "Good night, Grand·ma and Grand·pa!"',
              'Night, Raef asleep in bed with Oyen curled up beside him; Nenek and Atuk at the door, smiling.'),
         ],
         questions=[
             ('Haiwan apa ada di rumah Nenek?', 'Which animal lives at Grandma\'s house?', 4,
              [('🐰', 'arnab', 'rabbit'), ('🐱', 'kucing', 'cat'), ('🐔', 'ayam', 'chicken')], 1),
             ('Atuk ada apa yang besar?', 'What big thing does Grandpa have?', 6,
              [('🏍️', 'motosikal', 'motorbike'), ('🚌', 'bas', 'bus'), ('⛵', 'bot', 'boat')], 0),
             ('Mereka naik apa waktu petang?', 'What did they ride in the evening?', 9,
              [('🚂', 'kereta api', 'train'), ('🚁', 'helikopter', 'helicopter'), ('🛺', 'beca', 'trishaw')], 2),
         ]),
    dict(id='kemhutan', level=3,
         title=('Raef di Camp Hutan', 'Raef at Camp Hutan'),
         cover='Raef and his camp friends in a jungle clearing, cheering with arms up; a small palm-leaf triangle tent, a stream and tall green trees behind them.',
         pages=[
             ('Hari ini Raef pergi ke Camp Hutan Challenge Junior! Mula-mula, Raef daftar nama dan makan sarapan.', 'To·day Ra·ef goes to Camp Hu·tan Chal·lenge Ju·nior! First, Ra·ef signs in and eats break·fast.',
              'A camp registration table at the jungle edge; a Jurulatih writes Raef\'s name. Behind, kids eat breakfast (nasi lemak, bread, milk) at long tables.'),
             ('Semua kawan berkumpul. Mereka berdiri tegak dan nyanyi lagu Negaraku.', 'All the friends gath·er to·geth·er. They stand tall and sing Ne·ga·ra·ku.',
              'Opening: kids standing in neat lines, hands at their sides, singing; a Malaysian flag on a pole (no words).'),
             ('Jom masuk hutan! Mereka berjalan dalam hutan selama lima belas minit.', 'Let\'s go in·to the jun·gle! They walk in the jun·gle for fif·teen min·utes.',
              'The team walks in a line on a jungle trail, big leaves and tall trees all around; Raef in the middle with his dino backpack.'),
             ('Jurulatih potong akar pokok yang tergantung. Air menitis keluar! Raef minum air itu.', 'The trai·ner cuts a hang·ing tree root. Wa·ter drips out! Ra·ef has a drink.',
              'A long vine-like root hangs from a big tree; the Jurulatih has just cut it and clear water drips from the end into Raef\'s open mouth/cupped hands. Raef looks amazed.'),
             ('Mereka buat khemah dengan kayu dan daun palma. Khemah itu bentuk segi tiga!', 'They make a tent with sticks and palm leaves. The tent is shaped like a tri·an·gle!',
              'Kids help lean sticks into a triangle (A-frame) shelter and lay big palm leaves on top; Raef carries a palm leaf.'),
             ('Kawan Raef pura-pura cedera. Mereka balut kakinya dengan daun buluh.', 'Ra·ef\'s friend pre·tends to be hurt. They wrap his leg with bam·boo leaves.',
              'A friend sits on the ground smiling (pretend hurt); Raef and others gently wrap his leg with leaves and tie it with a strip of cloth.'),
             ('Sekarang giliran Raef! Kawan-kawan buat pengusung dengan dua batang kayu dan kain pelikat. Mereka angkat Raef!', 'Now it is Ra·ef\'s turn! His friends make a stretch·er with two sticks and a sa·rong. They car·ry Ra·ef!',
              'Four kids carry Raef lying on a stretcher made of two long poles and a checked kain pelikat (sarong); Raef giggling, a Jurulatih walking beside them.'),
             ('Mereka seberang anak sungai. Semua pegang tali kuat-kuat.', 'They cross a stream. Ev·ery·one holds the rope tight.',
              'A shallow, gentle stream with a rope tied across between two trees; kids walk through knee-deep water holding the rope, Jurulatih in the water helping.'),
             ('Mereka jalan dalam anak sungai kecil sampai ke hujung, balik ke tempat mula.', 'They walk a·long a lit·tle stream all the way back to the start.',
              'The team walks in a line in an ankle-deep little stream with smooth stones; the camp clearing is in sight ahead.'),
             ('Masa rehat! Raef minum teh dan makan kuih.', 'Break time! Ra·ef drinks tea and eats some snacks.',
              'Kids sit on logs under a tarp shelter; Raef holds a cup of tea and a piece of kuih, plates of kuih on a table.'),
             ('Semua masuk kolam berlumpur dan tangkap ikan bersama-sama. Mereka dapat dua belas ekor ikan!', 'Ev·ery·one gets in·to a mud·dy pond to catch fish to·geth·er. They catch twelve fish!',
              'Kids knee-deep in a brown muddy pond, very muddy and laughing; Raef holds up a wriggling fish; a basin on the bank with fish in it (12 if possible).'),
             ('Jurulatih tunjuk cara buat api dengan alat pencetus api. Percikan api keluar!', 'The trai·ner shows how to make fire with a fire start·er. Sparks fly out!',
              'The Jurulatih strikes a fire starter (ferro rod) over dry leaves and twigs; bright sparks; kids watch from a safe distance, Raef with wide eyes.'),
             ('Mereka bakar ikan atas api. Raef tunjuk ikannya kepada semua, kemudian makan. Sedapnya!', 'They cook the fish on the fire. Ra·ef shows his fish to ev·ery·one, then eats it. Yum·my!',
              'Fish on sticks roasting over a small campfire; Raef proudly holds up a cooked fish on a stick to the group, friends clapping.'),
             ('Akhir sekali, semua makan tengah hari bersama-sama. Raef penat tapi sangat gembira!', 'Last of all, ev·ery·one has lunch to·geth·er. Ra·ef is tired but ve·ry hap·py!',
              'Lunch on mats in the camp clearing; the team and Jurulatih eat together; Raef smiling, a bit muddy, giving a thumbs up.'),
         ],
         questions=[
             ('Raef minum air dari mana?', 'Where did Raef get water to drink?', 4,
              [('🌳', 'akar pokok', 'tree root'), ('🚰', 'paip', 'tap'), ('🥤', 'botol', 'bottle')], 0),
             ('Khemah daun palma bentuk apa?', 'What shape is the palm leaf tent?', 5,
              [('⭕', 'bulat', 'circle'), ('🟦', 'segi empat', 'square'), ('🔺', 'segi tiga', 'triangle')], 2),
             ('Mereka tangkap apa dalam kolam berlumpur?', 'What did they catch in the muddy pond?', 11,
              [('🐸', 'katak', 'frogs'), ('🐟', 'ikan', 'fish'), ('🦆', 'itik', 'ducks')], 1),
         ]),
]


def book_json(b):
    bid = b['id']
    pages = []
    for i, (ms, en_syl, _) in enumerate(b['pages'], 1):
        pages.append({
            'image': f'images/books/{bid}/p{i:02d}.webp',
            'text': {'ms': ms, 'en': en_syl.replace('·', '')},
            'syllables': {'en': en_syl},
        })
    qs = []
    for ins_ms, ins_en, page, opts, ans in b['questions']:
        qs.append({
            'instruction': {'ms': ins_ms, 'en': ins_en},
            'prompt': {'image': f'images/books/{bid}/p{page:02d}.webp'},
            'options': [{'emoji': e, 'sub': {'ms': ms, 'en': en}} for e, ms, en in opts],
            'optionSay': [{'ms': ms, 'en': en} for _, ms, en in opts],
            'answer': ans,
        })
    return {
        'id': bid,
        'level': b['level'],
        **({} if bid in READY else {'ready': False}),
        'title': {'ms': b['title'][0], 'en': b['title'][1]},
        'cover': f'images/books/{bid}/cover.webp',
        'pages': pages,
        'questions': qs,
    }


def picture_list():
    lv = {1: 'Level 1 (Mudah)', 2: 'Level 2 (Sederhana)', 3: 'Level 3 (Susah)'}
    out = ['# Baca Buku: pictures to draw', '',
           'Size: **1200 x 900 (landscape, 4:3)**, one picture per page plus a cover. '
           'No words inside the pictures (the app shows the text). '
           'Keep the same storybook style as the Sekolah and Taman books.', '',
           'File names: `assets/images/books/<book id>/cover.webp`, `p01.webp` ... `p10.webp` (or more pages). '
           'A sheet per book (cover + pages in a grid) is fine too; it gets cut into pages.', '',
           '## Characters', CAST, '']
    last = None
    for b in BOOKS:
        if b['level'] != last:
            out += [f'## {lv[b["level"]]}', '']
            last = b['level']
        out += [f'### {b["title"][1]} / {b["title"][0]}  (`{b["id"]}`)', '',
                f'- **Cover**: {b["cover"]}']
        for i, (ms, en, pic) in enumerate(b['pages'], 1):
            out.append(f'- **p{i:02d}** ({en.replace("·", "")}): {pic}')
        out.append('')
    return '\n'.join(out)


def main():
    for b in BOOKS:
        assert 10 <= len(b['pages']) <= 14, b['id']
        with open(os.path.join(BOOKS_DIR, f'{b["id"]}.json'), 'w', encoding='utf-8') as f:
            json.dump(book_json(b), f, ensure_ascii=False, indent=2)
            f.write('\n')
    idx_path = os.path.join(BOOKS_DIR, 'index.json')
    with open(idx_path, encoding='utf-8') as f:
        idx = json.load(f)
    for b in BOOKS:
        if b['id'] not in idx['books']:
            idx['books'].append(b['id'])
    # keep the shelf in level order (existing books first within a level)
    lvl = {}
    for bid in idx['books']:
        with open(os.path.join(BOOKS_DIR, f'{bid}.json'), encoding='utf-8') as f:
            lvl[bid] = json.load(f)['level']
    idx['books'].sort(key=lambda k: lvl[k])
    with open(idx_path, 'w', encoding='utf-8') as f:
        json.dump(idx, f, ensure_ascii=False, indent=2)
        f.write('\n')
    os.makedirs(os.path.join(ROOT, 'docs'), exist_ok=True)
    with open(os.path.join(ROOT, 'docs', 'BOOK_PICTURES.md'), 'w', encoding='utf-8') as f:
        f.write(picture_list() + '\n')
    print(len(BOOKS), 'books written; shelf:', idx['books'])


if __name__ == '__main__':
    main()
