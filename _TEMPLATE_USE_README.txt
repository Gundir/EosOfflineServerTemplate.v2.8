This template is designed to play recovered Milovana Eos & Flash teases on a PC or Mac. 
Send a message to indyc#2982 on discord if you need help walking you through it.

(Tease Recovery Using Windows)

1. Make sure you're working with a fresh template.(Copy paste EosOfflineServerTemplate-v2.5 and rename the copy as your tease name)

2. If you have existing tease JSON, delete existing eosscript.json from the new folder. 

3. Drop a copy of your own json in to the folder and rename it eosscript.json.  Skip to step 5.

4. If you're trying to recover an existing Eos or Flash tease, search google for the tease name, like:
site:milovana.com showtease math on the edge.  Right click the URL and copy it, make sure it has "showtease.php?id=" in the URL and save it for later.

5. Right-click geteosmedia.ps1 in your fresh tease template and select "Run with PowerShell"

6. If you have an existing eosscript.json you want to use, enter "y".  If not, enter "n" and then when prompted for tease ID, enter a known tease ID or paste in the URL you saved from step 4.

7. Wait for it to download.

8. Edit config.ini making sure to enter a reasonable title, author, and then choose a port. Try to select a port unique to the tease. If any two teases try to run with the same port at the same time, things will go all funky.  The tease, if you know it, can be used for the port.

9. Rename _Start This Tease.bat if you want.

10. Delete this readme and geteosmedia.* from the tease folder. At this point it should be playable!

11. Zip the tease up and distribute it.


