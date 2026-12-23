# Ryzom people texture fix: local test (before the Sunday patch)

This fix replaces `patch-voidforged-peoplefaces.MPQ`, the archive that `49_people_faces` adds this Sunday. If you already
tested 49's copy, this one replaces it. It still contains the face fix.

1. Close the game and VoidPatcher.
2. In your Hailstone client folder, open `archives\`. If `patch-voidforged-peoplefaces.MPQ` is there from the 49 test,
   rename it to `patch-voidforged-peoplefaces.MPQ.49`.
3. Copy `pack\archives\patch-voidforged-peoplefaces.MPQ` from this folder into the client's `archives\`.
   `patch-voidforged-people.MPQ` stays as it is.
4. Start the game **without VoidPatcher**. The patcher puts back any file that differs from the server copy.
5. Go to Silan Breach (rzsilan) and look at Nomis Merclao. The hair/headdress should have no red, yellow or green
   speckles; the chest should be brown cloth with laces, not black; the bracers should be plain cloth.
   Also worth a look: Chiang the Strong, Guilan Guiter, Unnoirin Cepao, Sterga Hamla, Aryu Ken, Milles Dodoine,
   Faecan Delared, Kami Envoy (all had speckled or blackened cloth or hair). The Fyros Rangers (races 10400/10401)
   and Fyros Villager are in the same fix.
6. To undo: delete the test file and rename `.49` back (or delete it too). Running VoidPatcher also restores it.

`people_before_after.png` shows, for each homin, the build that ships on the left and the fix on the right (offline
render of the actual BLP bytes, bind pose, front view; alpha ignored as in game). `nomis_before_after.png` is
Nomis alone.
