# Telemetry Launcher (WSL2)

## Cloning and Running on WSL2

1.On Ubuntu clone the repository and switch to the branch:

Bash
git clone [https://github.com/FIU-Panther-Robotics/FIU-Luna2-Pitbull.git](https://github.com/FIU-Panther-Robotics/FIU-Luna2-Pitbull.git)
cd FIU-Luna2-Pitbull
git checkout Vibrasu-patch-litchblick-launcher-wslv1.1

2. Ensure Unix (LF) line endings, mark the script executable, and run it:

Bash
sed -i 's/\r$//' scripts/launch_lichtblick.sh
chmod +x scripts/launch_lichtblick.sh
./scripts/launch_lichtblick.sh

3.Configure local overrides (optional):
Copy config.example.env to config.local.env (which is ignored by Git) to store your local defaults without committing private IPs or usernames:

Bash
cp config.example.env config.local.env
nano config.local.env
