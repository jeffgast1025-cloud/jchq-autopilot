"""Builds bible/specs/001-life-of-jesus.json (run: python3 bible/specs/001-life-of-jesus.py).
Beat = one narration line + one visual. Visual keys: img (painting id), map (route), verse (KJV quote over the painting).
Scripture on screen = KJV (public domain). Narration = plain modern English that follows the Gospel text."""
import json, pathlib

IMG = {
 # id: ChatGPT prompt (style suffix from BIBLE.md is added automatically)
 "h_cross_dawn": "Three empty wooden crosses on a rocky hill outside Jerusalem at dawn, storm clouds breaking, a single shaft of light",
 "h_tomb": "An open rock-cut tomb in a garden at sunrise, a huge round stone rolled aside, white linen cloths inside, light pouring out",
 "h_crowd_hill": "Jesus seen from behind on a grassy hillside above the Sea of Galilee, speaking to a crowd of thousands, golden afternoon",
 "h_manger": "Night inside a stone stable in Bethlehem, a newborn wrapped in cloth lying in a feeding trough, Mary and Joseph kneeling, lamplight",
 "w_rome": "Roman legionaries marching through a narrow stone street in 1st-century Judea, Jewish villagers watching from doorways, dust and hard sun",
 "w_scroll": "An old rabbi reading a Hebrew scroll by oil lamp in a synagogue, deep shadows, Isaiah scroll unrolled",
 "b_journey": "Joseph leading a donkey carrying a pregnant Mary along a rocky road toward Bethlehem at dusk, hills of Judea",
 "b_shepherds": "Shepherds in a dark field near Bethlehem shielding their eyes as a brilliant angel appears in the night sky, sheep scattering",
 "b_magi": "Three wise men from the East on camels crossing a desert at night beneath one bright star, rich robes",
 "b_gifts": "The wise men kneeling inside a simple house offering gold, frankincense and myrrh to the young child on Mary's lap",
 "b_herod": "King Herod the Great on a throne in a torch-lit palace hall, paranoid and furious, Roman-style architecture",
 "b_egypt": "Joseph, Mary and the child fleeing by night on a donkey toward Egypt, desert dunes, moonlight",
 "n_workshop": "A carpenter's workshop in Nazareth, a young Jewish man about 20 shaping a wooden beam with a hand adze, sawdust in the light",
 "n_temple12": "A twelve-year-old Jewish boy sitting among bearded teachers in the courts of the Jerusalem Temple, the teachers astonished",
 "j_jordan": "John the Baptist in camel-hair clothing standing waist-deep in the Jordan River baptizing people, crowds on the bank",
 "j_dove": "Jesus rising from the Jordan River, heavens opening above, a white dove descending in a column of light",
 "j_desert": "Jesus alone in the Judean wilderness, gaunt after forty days, barren rock and heat haze, a single figure in the vast desert",
 "j_stones": "Close-up of a weathered hand resting near smooth round desert stones shaped like loaves of bread, harsh sunlight",
 "g_cana": "A crowded Jewish wedding feast at Cana at night, servants pouring red wine from large stone water jars, guests amazed",
 "g_boats": "Fishermen Simon and Andrew casting a net from a wooden boat on the Sea of Galilee at sunrise, Jesus standing on the shore",
 "g_follow": "Two fishermen leaving their nets and boat on the shore to follow Jesus along the beach, morning mist on the lake",
 "g_sermon": "Jesus seated on a hillside teaching a vast crowd, Sea of Galilee shining below, wildflowers, warm evening light",
 "g_loaves": "Disciples handing out bread and fish from baskets to thousands of people sitting on green grass on a hillside",
 "g_storm": "A small wooden boat in a violent night storm on the Sea of Galilee, terrified disciples, a figure walking on the waves toward them",
 "g_peter": "Peter sinking into dark waves, reaching up, Jesus gripping his hand, lightning in the background",
 "g_lazarus": "Outside a rock tomb in Bethany, Lazarus emerging wrapped in grave cloths, Martha and Mary weeping, crowd stunned",
 "r_donkey": "Jesus riding a donkey through the gate of Jerusalem, crowds waving palm branches and spreading cloaks on the road",
 "r_temple": "Jesus overturning the tables of money changers in the Temple courts, coins flying, doves escaping cages, merchants shouting",
 "r_plot": "Temple priests whispering together in a dark colonnade at night, one passing a bag of silver coins to Judas",
 "l_supper": "The Last Supper in an upper room lit by oil lamps, Jesus breaking bread, twelve disciples around a low table",
 "l_gethsemane": "Jesus praying alone in anguish among ancient olive trees in Gethsemane at night, moonlight, sleeping disciples in the distance",
 "l_arrest": "Soldiers with torches arresting Jesus in the olive garden at night, Judas stepping back, chaos and drawn swords",
 "l_rooster": "Peter weeping by a courtyard fire at dawn as a rooster crows on a wall, a servant girl pointing at him",
 "c_pilate": "Pontius Pilate washing his hands in a basin before a shouting crowd, Jesus standing bound and silent, Roman praetorium",
 "c_thorns": "Close-up of a crown of thorns resting on a stone step, drops of blood, harsh light",
 "c_road": "Jesus carrying a heavy wooden beam through a narrow Jerusalem street toward Golgotha, crowds and soldiers, dust",
 "c_cross": "The crucifixion on Golgotha seen from a distance under a black midday sky, three crosses silhouetted, mourners below",
 "c_veil": "The great curtain of the Jerusalem Temple torn in two from top to bottom, light breaking through, priests falling back",
 "e_women": "Mary Magdalene and other women carrying spice jars to a garden tomb before dawn, mist, first light",
 "e_risen": "Mary Magdalene turning in surprise in the garden as a man in white stands among the trees in dawn light, face hidden in glow",
 "e_thomas": "Thomas reaching toward the scarred hand of the risen Jesus in a lamplit room, the other disciples watching in awe",
 "e_ascension": "Jesus ascending into bright clouds above the Mount of Olives, disciples looking up, Jerusalem far below",
 "end_road": "An ancient road stretching toward Jerusalem at golden hour, empty, inviting, cinematic wide shot",
}

# routes use place names from bible.py PLACES
B = []  # sections
def sec(title, num, beats): B.append({"num": num, "title": title, "beats": beats})

sec("", 0, [  # HOOK
 {"say": "He was born in a stable, in a nation ruled by Rome.", "img": "h_manger"},
 {"say": "He never wrote a book. He never led an army. He never travelled more than a few days' walk from home.", "img": "h_crowd_hill"},
 {"say": "He was executed at about thirty three, like a common criminal.", "img": "h_cross_dawn"},
 {"say": "And yet, three days later, his followers said the tomb was empty. And they were willing to die rather than take it back.", "img": "h_tomb"},
 {"say": "Today, more than two billion people follow him. This is the entire life of Jesus, from Bethlehem to the empty tomb, the way the four Gospels tell it.", "img": "end_road"},
])
sec("A World Waiting", 1, [
 {"say": "To understand Jesus, you have to understand the world he was born into.", "img": "w_rome"},
 {"say": "Israel was an occupied land. Roman soldiers walked its roads, and Rome's chosen king, Herod the Great, ruled from Jerusalem.", "img": "w_rome"},
 {"say": "For centuries, the Jewish prophets had promised that God would send a Messiah, an anointed king from the family of David, who would set his people free.", "img": "w_scroll"},
 {"say": "One prophet, Micah, even named the town where he would come from.", "img": "w_scroll",
  "verse": {"text": "But thou, Bethlehem Ephratah... out of thee shall he come forth unto me that is to be ruler in Israel.", "ref": "Micah 5:2"}},
 {"say": "Bethlehem was a tiny village a few miles south of Jerusalem. And that is exactly where this story begins.", "map": {"show": ["Jerusalem", "Bethlehem"], "focus": "judea"}},
])
sec("Born in Bethlehem", 2, [
 {"say": "Luke tells us that Caesar Augustus ordered a census of the whole Roman world, and everyone had to register in their family's hometown.", "img": "b_journey"},
 {"say": "So a carpenter named Joseph travelled south from Nazareth in Galilee to Bethlehem, with Mary, who was pledged to marry him and was expecting a child.", "map": {"route": ["Nazareth", "Bethlehem"], "focus": "land"}},
 {"say": "There was no room for them in the guest room. When the baby came, Mary wrapped him in cloth and laid him in a manger, a feeding trough for animals.", "img": "h_manger"},
 {"say": "That night, shepherds in the nearby fields saw an angel, and heard a message that would echo for two thousand years.", "img": "b_shepherds",
  "verse": {"text": "For unto you is born this day in the city of David a Saviour, which is Christ the Lord.", "ref": "Luke 2:11"}},
 {"say": "Matthew adds another visit. Wise men from the East followed a star all the way to Judea, searching for a newborn king.", "img": "b_magi"},
 {"say": "When they found the child, they bowed down and gave him gifts of gold, frankincense and myrrh.", "img": "b_gifts"},
 {"say": "But King Herod had heard the words 'newborn king', and he would allow no rival. He ordered every boy in Bethlehem two years old and under to be killed.", "img": "b_herod"},
 {"say": "But Joseph had been warned in a dream. He took Mary and the child and fled by night, all the way to Egypt.", "img": "b_egypt"},
 {"say": "Only after Herod died did they come back, and they settled in a small town in Galilee called Nazareth.", "map": {"route": ["Bethlehem", "Egypt", "Nazareth"], "focus": "wide"}},
])
sec("The Silent Years", 3, [
 {"say": "For almost thirty years, the Gospels go nearly silent.", "img": "n_workshop"},
 {"say": "Jesus grew up in Nazareth, a small hillside village. Mark calls him 'the carpenter', a builder who worked with wood and stone, like Joseph.", "img": "n_workshop"},
 {"say": "Luke gives us one single scene from his childhood. At twelve years old, his family went to Jerusalem for Passover.", "img": "n_temple12"},
 {"say": "On the way home, Mary and Joseph realised he was missing. After three days of searching, they found him in the Temple, sitting with the teachers, asking questions. Everyone was amazed at his understanding.", "img": "n_temple12"},
 {"say": "When his mother asked why he'd done this, his answer hinted at everything that was coming.", "img": "n_temple12",
  "verse": {"text": "How is it that ye sought me? wist ye not that I must be about my Father's business?", "ref": "Luke 2:49"}},
])
sec("The River and the Desert", 4, [
 {"say": "Around the age of thirty, Jesus walked south to the Jordan River.", "map": {"route": ["Nazareth", "Jordan"], "focus": "land"}},
 {"say": "A wild prophet named John was baptizing crowds there, calling Israel to turn back to God, and telling them that someone far greater was coming after him.", "img": "j_jordan"},
 {"say": "When Jesus came up out of the water, the Gospels say the heavens opened, the Spirit came down like a dove, and a voice spoke.", "img": "j_dove",
  "verse": {"text": "This is my beloved Son, in whom I am well pleased.", "ref": "Matthew 3:17"}},
 {"say": "Then, instead of beginning his work, he walked into the wilderness, and fasted for forty days.", "img": "j_desert"},
 {"say": "Starving and alone, he was tempted by the devil. First: if you are the Son of God, turn these stones into bread.", "img": "j_stones"},
 {"say": "He answered with the words of Scripture.", "img": "j_desert",
  "verse": {"text": "It is written, Man shall not live by bread alone, but by every word that proceedeth out of the mouth of God.", "ref": "Matthew 4:4"}},
 {"say": "Three times he was tempted. Three times he refused. And he came out of the desert ready.", "img": "j_desert"},
])
sec("Twelve Men and a Message", 5, [
 {"say": "Jesus made his home base in Capernaum, a fishing town on the shore of the Sea of Galilee.", "map": {"show": ["Nazareth", "Capernaum", "Cana"], "focus": "galilee"}},
 {"say": "His first sign, John says, happened at a wedding in Cana, where he turned six stone jars of water into wine.", "img": "g_cana"},
 {"say": "Walking by the lake, he saw two brothers, Simon and Andrew, casting their nets.", "img": "g_boats",
  "verse": {"text": "Follow me, and I will make you fishers of men.", "ref": "Matthew 4:19"}},
 {"say": "And they left their nets, and followed him. So did James and John. In the end he chose twelve: fishermen, a tax collector, a zealot, ordinary men.", "img": "g_follow"},
 {"say": "Then, on a hillside, he gave the most famous sermon in history. And it turned the world upside down.", "img": "g_sermon"},
 {"say": "The poor in spirit, the mourners, the meek, the peacemakers, these, he said, are the blessed ones.", "img": "g_sermon",
  "verse": {"text": "Blessed are the meek: for they shall inherit the earth.", "ref": "Matthew 5:5"}},
 {"say": "Love your enemies. Pray for the people who hurt you. Don't just avoid murder, don't even hold on to hatred. No one had ever heard a teacher speak like this.", "img": "h_crowd_hill"},
])
sec("Signs and Wonders", 6, [
 {"say": "Crowds began to follow him everywhere, because the Gospels say he did things no one could explain.", "img": "g_sermon"},
 {"say": "One evening, more than five thousand men, plus women and children, were stranded with him far from any town. All the disciples could find was five loaves and two fish.", "img": "g_loaves"},
 {"say": "Jesus gave thanks, broke the bread, and kept handing it out. Everyone ate until they were full, and twelve baskets of leftovers were gathered. It's the only miracle, apart from the resurrection, recorded in all four Gospels.", "img": "g_loaves"},
 {"say": "That same night, the disciples were rowing across the lake in a storm, when they saw a figure walking toward them on the water.", "img": "g_storm"},
 {"say": "Peter stepped out of the boat, and walked too, until he looked at the wind and the waves, and began to sink. Jesus caught his hand.", "img": "g_peter"},
 {"say": "But the sign that sealed his fate happened in Bethany. His friend Lazarus had been dead and buried for four days.", "img": "g_lazarus"},
 {"say": "Standing at the tomb, Jesus wept. Then he called out, and Lazarus walked out, still wrapped in his grave clothes.", "img": "g_lazarus",
  "verse": {"text": "I am the resurrection, and the life: he that believeth in me, though he were dead, yet shall he live.", "ref": "John 11:25"}},
 {"say": "From that day on, John writes, the religious leaders made plans to kill him.", "img": "r_plot"},
])
sec("The Road to Jerusalem", 7, [
 {"say": "Jesus knew what waited for him in Jerusalem, and he went anyway.", "map": {"route": ["Capernaum", "Jordan", "Jericho", "Jerusalem"], "focus": "land"}},
 {"say": "It was the week of Passover, and the city was packed with pilgrims. He rode in on a donkey, just as the prophet Zechariah had described the coming king.", "img": "r_donkey"},
 {"say": "The crowds tore palm branches from the trees and threw their cloaks on the road, shouting Hosanna! Blessed is he that cometh in the name of the Lord!", "img": "r_donkey"},
 {"say": "Then he walked into the Temple, saw the money changers and the merchants, and overturned their tables.", "img": "r_temple",
  "verse": {"text": "My house shall be called the house of prayer; but ye have made it a den of thieves.", "ref": "Matthew 21:13"}},
 {"say": "To the leaders, this was the last straw. And one of his own twelve, Judas Iscariot, went to them with an offer. For thirty pieces of silver, he would hand Jesus over.", "img": "r_plot"},
])
sec("The Last Night", 8, [
 {"say": "On Thursday night, Jesus shared a final Passover meal with his disciples in an upper room.", "img": "l_supper"},
 {"say": "He took bread, broke it, and said, this is my body. He took the cup and said, this is my blood, poured out for many. And he told them that one of them would betray him.", "img": "l_supper"},
 {"say": "Peter swore he would never fall away. Jesus told him that before the rooster crowed, he would deny him three times.", "img": "l_supper"},
 {"say": "Later, in the olive garden of Gethsemane, Jesus prayed in such anguish that Luke says his sweat fell like drops of blood.", "img": "l_gethsemane",
  "verse": {"text": "O my Father, if it be possible, let this cup pass from me: nevertheless not as I will, but as thou wilt.", "ref": "Matthew 26:39"}},
 {"say": "Then torches appeared between the trees. Judas led the soldiers to him, and greeted him with a kiss. The disciples scattered.", "img": "l_arrest"},
 {"say": "In the high priest's courtyard, Peter was recognised three times, and three times he said, I don't know the man. Then the rooster crowed, and Peter went out and wept bitterly.", "img": "l_rooster"},
])
sec("The Cross", 9, [
 {"say": "By morning, Jesus stood before the Roman governor, Pontius Pilate.", "img": "c_pilate"},
 {"say": "Pilate found no crime worth death. He offered to release one prisoner for the feast, Jesus, or a rebel named Barabbas. The crowd chose Barabbas.", "img": "c_pilate"},
 {"say": "Pilate washed his hands in front of them, and handed Jesus over. The soldiers beat him, and twisted a crown of thorns onto his head.", "img": "c_thorns"},
 {"say": "Then he carried his cross out of the city, to a place called Golgotha, the place of the skull.", "img": "c_road"},
 {"say": "There they crucified him, between two criminals. From noon until three in the afternoon, darkness covered the land.", "img": "c_cross"},
 {"say": "And then, John records, he spoke his final words.", "img": "c_cross",
  "verse": {"text": "It is finished: and he bowed his head, and gave up the ghost.", "ref": "John 19:30"}},
 {"say": "At that moment, the Gospels say, the great curtain in the Temple was torn in two, from top to bottom.", "img": "c_veil"},
 {"say": "His body was taken down and laid in a new tomb cut from the rock, owned by a rich man named Joseph of Arimathea. A huge stone was rolled across the entrance, and Roman guards were posted outside.", "img": "h_tomb"},
])
sec("The Empty Tomb", 10, [
 {"say": "Early on Sunday morning, Mary Magdalene and other women came to the tomb with spices, to finish the burial.", "img": "e_women"},
 {"say": "The stone had been rolled away. The tomb was empty. And an angel spoke to them.", "img": "h_tomb",
  "verse": {"text": "He is not here: for he is risen, as he said.", "ref": "Matthew 28:6"}},
 {"say": "Outside, Mary turned and saw a man she thought was the gardener, until he said her name. It was Jesus.", "img": "e_risen"},
 {"say": "Over the next forty days, the Gospels and the book of Acts say he appeared again and again. To Peter. To two travellers on the road to Emmaus. To the eleven, behind locked doors.", "img": "e_thomas"},
 {"say": "Thomas, who had refused to believe, touched the scars in his hands, and said, my Lord and my God.", "img": "e_thomas"},
 {"say": "Finally, on the Mount of Olives, he gave them one last command, to go and make disciples of all nations, and he was taken up into the clouds.", "img": "e_ascension"},
 {"say": "Those eleven frightened men walked back into Jerusalem, and within a few weeks, thousands were following the man they said had beaten death.", "img": "end_road"},
 {"say": "That is the life of Jesus. But each of the four Gospels tells it in its own way, and in the next video, we'll walk through the Gospel of Mark, the fastest, rawest account of them all.", "img": "end_road"},
])

spec = {
 "id": "001-life-of-jesus",
 "title": "The Entire Life of Jesus Explained",
 "thumb": {"img": "c_cross", "words": ["THE ENTIRE", "LIFE OF JESUS"]},
 "images": IMG,
 "sections": B,
 "youtube": {
  "title": "The Entire Life of Jesus Explained (Bethlehem to the Empty Tomb)",
  "tags": ["jesus", "life of jesus", "bible stories", "gospels", "bible explained", "jesus christ", "matthew mark luke john"],
  "description_head": "The complete story of Jesus, from his birth in Bethlehem to the empty tomb, told the way the four Gospels record it. Scripture on screen is from the King James Version.",
 },
}
out = pathlib.Path(__file__).with_suffix(".json")
out.write_text(json.dumps(spec, indent=1, ensure_ascii=False))
words = sum(len(b["say"].split()) for s in B for b in s["beats"])
print(out, "beats", sum(len(s["beats"]) for s in B), "words", words, "~min", round(words / 140, 1), "images", len(IMG))
