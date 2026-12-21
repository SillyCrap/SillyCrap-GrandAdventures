# Online co-op from the title

Open **Online Co-op** before starting local gameplay.

- **Host New Game** names a new adventure and starts hosting when the new
  world is ready. **Host Saved Game** loads the selected slot and hosts it.
  Canceling the save picker returns to the Online Co-op page.
- On the other device, choose a discovered game on the same network or
  enter the host's reachable IP address and select **Join**. Joining waits
  on the title screen for the host to assign a seat. Back or **Cancel
  Connection** cancels a pending join.
- The host keeps the adventure and progress. A title-screen guest gets one
  local controller/keyboard seat, and cannot write the host's adventure
  into their local save.

Discovery is LAN-only. Direct connections use the game's existing UDP
port 47810 and require an address reachable from the joining device.
This adds no matchmaking, relay, accounts, invites over the internet, or
automatic router setup. Start with devices on the same Wi-Fi.

Run `sh tests/title_online_coop_qa.sh` from the repository to open two
independent real scenes over loopback and test title Host and title Join.
