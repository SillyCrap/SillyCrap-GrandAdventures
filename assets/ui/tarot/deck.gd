extends RefCounted
## Authentic current Tarot folder; all direct faces -1 through 24; Archive excluded.
const BACK_PATH := "res://assets/ui/tarot/back.jpg"
const BACK_THUMB_PATH := "res://assets/ui/tarot/thumb_back.jpg"
const CARDS := [
  {
    "id": -1,
    "title": "Feral Stiffles",
    "face": "res://assets/ui/tarot/face_minus_01.jpg",
    "thumb": "res://assets/ui/tarot/thumb_minus_01.jpg"
  },
  {
    "id": 0,
    "title": "The Fool",
    "face": "res://assets/ui/tarot/face_00.jpg",
    "thumb": "res://assets/ui/tarot/thumb_00.jpg"
  },
  {
    "id": 1,
    "title": "Spore Rot Alchemist",
    "face": "res://assets/ui/tarot/face_01.jpg",
    "thumb": "res://assets/ui/tarot/thumb_01.jpg"
  },
  {
    "id": 2,
    "title": "Venom Coil Medusa",
    "face": "res://assets/ui/tarot/face_02.webp",
    "thumb": "res://assets/ui/tarot/thumb_02.webp"
  },
  {
    "id": 3,
    "title": "Swarm Blight Queen",
    "face": "res://assets/ui/tarot/face_03.jpg",
    "thumb": "res://assets/ui/tarot/thumb_03.jpg"
  },
  {
    "id": 4,
    "title": "The Emperor",
    "face": "res://assets/ui/tarot/face_04.jpg",
    "thumb": "res://assets/ui/tarot/thumb_04.jpg"
  },
  {
    "id": 5,
    "title": "Larry The Lama",
    "face": "res://assets/ui/tarot/face_05.jpg",
    "thumb": "res://assets/ui/tarot/thumb_05.jpg"
  },
  {
    "id": 6,
    "title": "The Lover",
    "face": "res://assets/ui/tarot/face_06.jpg",
    "thumb": "res://assets/ui/tarot/thumb_06.jpg"
  },
  {
    "id": 7,
    "title": "Cinder Draught Casey",
    "face": "res://assets/ui/tarot/face_07.jpg",
    "thumb": "res://assets/ui/tarot/thumb_07.jpg"
  },
  {
    "id": 8,
    "title": "Strength",
    "face": "res://assets/ui/tarot/face_08.jpg",
    "thumb": "res://assets/ui/tarot/thumb_08.jpg"
  },
  {
    "id": 9,
    "title": "Rot Carapace Turtle",
    "face": "res://assets/ui/tarot/face_09.webp",
    "thumb": "res://assets/ui/tarot/thumb_09.webp"
  },
  {
    "id": 10,
    "title": "The Beast",
    "face": "res://assets/ui/tarot/face_10.jpg",
    "thumb": "res://assets/ui/tarot/thumb_10.jpg"
  },
  {
    "id": 11,
    "title": "Leapfrog",
    "face": "res://assets/ui/tarot/face_11.jpg",
    "thumb": "res://assets/ui/tarot/thumb_11.jpg"
  },
  {
    "id": 12,
    "title": "Dread Chord Alpaca",
    "face": "res://assets/ui/tarot/face_12.jpg",
    "thumb": "res://assets/ui/tarot/thumb_12.jpg"
  },
  {
    "id": 13,
    "title": "Tyrant Belton The Bull",
    "face": "res://assets/ui/tarot/face_13.jpg",
    "thumb": "res://assets/ui/tarot/thumb_13.jpg"
  },
  {
    "id": 14,
    "title": "Iron Horn Crone",
    "face": "res://assets/ui/tarot/face_14.jpg",
    "thumb": "res://assets/ui/tarot/thumb_14.jpg"
  },
  {
    "id": 15,
    "title": "The Devil",
    "face": "res://assets/ui/tarot/face_15.jpg",
    "thumb": "res://assets/ui/tarot/thumb_15.jpg"
  },
  {
    "id": 16,
    "title": "The Ruin",
    "face": "res://assets/ui/tarot/face_16.jpg",
    "thumb": "res://assets/ui/tarot/thumb_16.jpg"
  },
  {
    "id": 17,
    "title": "The Star",
    "face": "res://assets/ui/tarot/face_17.jpg",
    "thumb": "res://assets/ui/tarot/thumb_17.jpg"
  },
  {
    "id": 18,
    "title": "Feral Honey Thief Cats",
    "face": "res://assets/ui/tarot/face_18.jpg",
    "thumb": "res://assets/ui/tarot/thumb_18.jpg"
  },
  {
    "id": 19,
    "title": "Plague Swarm Village Rats",
    "face": "res://assets/ui/tarot/face_19.webp",
    "thumb": "res://assets/ui/tarot/thumb_19.webp"
  },
  {
    "id": 20,
    "title": "Riot Croak Ralph",
    "face": "res://assets/ui/tarot/face_20.jpg",
    "thumb": "res://assets/ui/tarot/thumb_20.jpg"
  },
  {
    "id": 21,
    "title": "Black Siren Patrol",
    "face": "res://assets/ui/tarot/face_21.webp",
    "thumb": "res://assets/ui/tarot/thumb_21.webp"
  },
  {
    "id": 22,
    "title": "Berry Mad Jui Jui",
    "face": "res://assets/ui/tarot/face_22.jpg",
    "thumb": "res://assets/ui/tarot/thumb_22.jpg"
  },
  {
    "id": 23,
    "title": "Shadow Ferry Dolphin",
    "face": "res://assets/ui/tarot/face_23.jpg",
    "thumb": "res://assets/ui/tarot/thumb_23.jpg"
  },
  {
    "id": 24,
    "title": "The Ring Tyrant Slug",
    "face": "res://assets/ui/tarot/face_24.jpg",
    "thumb": "res://assets/ui/tarot/thumb_24.jpg"
  }
]
