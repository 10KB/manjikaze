# Dual Boot

Manjikaze can share a computer with Windows, with another Linux distribution such as Ubuntu, or with a second Manjikaze installation. Read [Before You Start](#before-you-start) first, then go to the section for your situation:

- [Windows](#windows)
- [Ubuntu and Other Linux Distributions](#ubuntu-and-other-linux-distributions)
- [Second Manjikaze](#second-manjikaze)

Each section covers both directions: adding Manjikaze to a computer that already has the other operating system, and adding the other operating system to an existing Manjikaze. Steps that are the same for every operating system are in [Common Procedures](#common-procedures).

::: danger Back up first
Every partitioning step on this page can destroy data if you select the wrong partition. Back up everything that isn't stored in a remote Git repository, and make sure your passwords, recovery keys and YubiKey secrets are in Bitwarden before you start.
:::

## Before You Start

### How Manjikaze Boots

Full disk encryption makes dual booting harder than usual. The standard [installation](installation.md) ("Erase disk" with "Encrypt system") creates this layout:

| Partition | Mounted at | Contains | Encrypted |
| --- | --- | --- | --- |
| EFI System Partition (ESP), FAT32 | `/boot/efi` | GRUB bootloader in `EFI/Manjaro/grubx64.efi` and a fallback copy in `EFI/boot/bootx64.efi` | No |
| LUKS partition, ext4 | `/` | Everything else, **including `/boot`**: kernels, initramfs and the GRUB menu | Yes |

During boot:

1. The UEFI firmware starts GRUB from the ESP.
2. GRUB asks for your password and unlocks the LUKS partition. This takes about a minute, because GRUB's key derivation is slow.
3. GRUB reads its menu from `/boot/grub` and loads the kernel and initramfs.
4. The initramfs opens the root partition again. If you configured [YubiKey disk encryption](../security/disk-encryption.md), this is where it asks for your YubiKey.

This affects every dual boot setup:

- **The GRUB menu is encrypted.** GRUB asks for the Manjikaze password *before* it shows the menu. Starting another operating system through Manjikaze's GRUB requires the Manjikaze password.
- **Other operating systems can't see Manjikaze.** `os-prober`, which GRUB uses to find other systems, can't look inside an encrypted partition.
- **The ESP is shared and unencrypted.** All operating systems on a disk normally share one ESP, and each writes its own folder to it. Installers and bootloader updates can overwrite or reorder each other's boot entries.

### Choosing a Setup

- **Choose the operating system in the UEFI firmware boot menu.** Every operating system keeps its own bootloader and its own encryption. You pick one at power-on with the one-time boot menu key (usually `F12`, `F11`, `F8` or `Esc`, depending on the manufacturer). Nobody needs the Manjikaze password to start the other system.
- **Give each operating system its own disk if you can.** Each disk then has its own ESP, so the systems can't overwrite each other's bootloader files. This is the safest setup, and the only one we recommend for two Manjikaze installations.

### General Risks

These risks apply to every dual boot setup. The sections for [Windows](#windows-risks), [Linux](#linux-risks) and [a second Manjikaze](#second-manjikaze) list the risks specific to them.

| Risk | What happens | Prevention |
| --- | --- | --- |
| Data loss while partitioning | Formatting or deleting the wrong partition destroys an operating system or its data | Back up first. Never format an existing ESP. Check the installer summary before you confirm |
| Secure Boot | Manjaro doesn't support Secure Boot. Manjikaze won't start while it is on | Turn off Secure Boot in the UEFI firmware settings. On Windows, suspend BitLocker first |
| Another OS takes over booting | Installers make their own bootloader the default. Manjikaze seems to be gone, but it's only lower in the boot order | Use the firmware boot menu or [fix the boot order](#fixing-the-boot-order) |
| GRUB can't unlock LUKS2 with Argon2 | Converting Manjikaze's partition to LUKS2 with the Argon2 key derivation (a common tip in other guides) makes it unbootable with GRUB | Don't convert the Manjikaze partition |

### Security Considerations

- **Only dual boot with operating systems you trust.** The ESP is unencrypted. Someone with administrator rights on the other operating system can replace Manjikaze's GRUB with a modified version that records your password. This is the "evil maid" attack described in [Disk Encryption](../security/disk-encryption.md#limitations).
- **The other operating system is not managed by Manjikaze.** Security audits, updates and YubiKey integration only apply to Manjikaze. Keep your work and your secrets in Manjikaze.
- **Encrypt the other operating system too.** An unencrypted operating system can't read Manjikaze's encrypted data, but everything stored on the unencrypted system is readable by anyone with access to the computer.

## Windows

### Windows Risks

| Risk | What happens | Prevention |
| --- | --- | --- |
| BitLocker recovery | Windows asks for the BitLocker recovery key after boot changes: a new bootloader, a changed boot order, disabled Secure Boot, or booting Windows through GRUB | Save the recovery key in Bitwarden and suspend BitLocker before you change anything |
| Automatic encryption | A clean Windows 11 (24H2 or later) install turns on device encryption automatically on supported hardware | Save the recovery key right after you install Windows |
| Fast Startup | Windows hibernates instead of shutting down. Its NTFS partitions stay locked and can be damaged when another OS writes to them | Turn off Fast Startup and hibernation |
| Windows updates | Updates can move Windows Boot Manager back to the top of the boot order | Use the firmware boot menu or [fix the boot order](#fixing-the-boot-order) again |
| Clock differences | Windows keeps the hardware clock in local time and Linux keeps it in UTC, so the clock is wrong after switching | See [Clock Differences](#clock-differences) |

Manjikaze's GRUB menu can't be used to start Windows without the Manjikaze password. Use the firmware boot menu to choose between Windows and Manjikaze.

### Install Manjikaze Next to Windows

Complete the regular [preparations](preparations.md) first. Then:

1. **Check the boot mode**
   - Run `msinfo32` and check that "BIOS Mode" says "UEFI"

2. **Save the BitLocker recovery key**
   - Run `manage-bde -protectors -get C:` in an administrator terminal, or find the key at [aka.ms/myrecoverykey](https://aka.ms/myrecoverykey) if you sign in with a Microsoft account
   - Store the recovery key in Bitwarden

3. **Suspend BitLocker**
   - Run in an administrator PowerShell:

   ```powershell
   Suspend-BitLocker -MountPoint "C:" -RebootCount 0
   ```

   - BitLocker stays suspended until you resume it in step 9

4. **Turn off Fast Startup and hibernation**
   - Run in an administrator terminal:

   ```powershell
   powercfg /h off
   ```

5. **Shrink the Windows partition**
   - Open Disk Management, right-click the Windows partition and choose "Shrink Volume"
   - Leave the freed space **unallocated**. Plan for at least 100 GB; Docker images and dependencies add up quickly

6. **Turn off Secure Boot**
   - Open the UEFI firmware settings and turn off Secure Boot. The exact steps depend on the manufacturer

7. **Install Manjikaze**
   - Follow [Installing Manjikaze Next to Another OS](#installing-manjikaze-next-to-another-os)

8. **Check that both systems start**
   - After installation the computer starts Manjikaze's GRUB by default
   - Start Windows through the firmware boot menu
   - To start Windows by default instead, [fix the boot order](#fixing-the-boot-order)

9. **Resume BitLocker**
   - Start Windows and run in an administrator PowerShell:

   ```powershell
   Resume-BitLocker -MountPoint "C:"
   ```

   - If Windows asks for the recovery key on the first start, enter it once. Windows then accepts the new boot configuration

10. **Fix the clock**
    - See [Clock Differences](#clock-differences)

### Install Windows Next to Manjikaze

1. **Make room for Windows**
   - You need unallocated space on the disk, or a second disk. See [Making Room on an Encrypted Disk](#making-room-on-an-encrypted-disk)
   - Leave Secure Boot off

2. **Install Windows**
   - In Windows Setup, select the **unallocated space** and click "Next". Windows creates its own partitions there and reuses the existing ESP
   - Don't delete or format any existing partition. Windows shows the Manjikaze partition as an unknown partition

3. **Save the BitLocker recovery key**
   - A clean Windows 11 install often turns on device encryption automatically
   - Run `manage-bde -protectors -get C:` in an administrator terminal and store the key in Bitwarden

4. **Turn off Fast Startup and hibernation**
   - Run `powercfg /h off` in an administrator terminal

5. **Start Manjikaze again**
   - Windows makes Windows Boot Manager the default. Manjikaze's files and boot entry still exist
   - Start Manjikaze through the firmware boot menu
   - To start Manjikaze by default again, [fix the boot order](#fixing-the-boot-order)

6. **Fix the clock**
   - See [Clock Differences](#clock-differences)

### Clock Differences

Windows keeps the hardware clock in local time and Linux keeps it in UTC, so the clock is off by your time zone offset after switching. Let Manjikaze use local time:

```bash
sudo timedatectl set-local-rtc 1 --adjust-system-clock
```

## Ubuntu and Other Linux Distributions

The examples use Ubuntu. Other distributions that use GRUB work the same way, but their installers and menus differ.

### Linux Risks

| Risk | What happens | Prevention |
| --- | --- | --- |
| Not listed in the GRUB menu | `os-prober` can't look inside encrypted partitions. Ubuntu's GRUB won't list Manjikaze, and Manjikaze's GRUB won't list an encrypted Ubuntu. On Manjaro, `os-prober` is also disabled by default | Use the firmware boot menu, or [start Linux by default](#starting-linux-by-default) with a Manjikaze menu entry |
| Ubuntu encryption limits | The Ubuntu Desktop installer (24.04 and later) only offers encryption when it erases the whole disk | Install Ubuntu on its own disk, or check the release notes of the version you install |

### Install Manjikaze Next to Linux

Complete the regular [preparations](preparations.md) first. Then:

1. **Check the boot mode**
   - Check that the directory `/sys/firmware/efi` exists. If it doesn't, the existing Linux boots in legacy BIOS mode and can't share a disk with Manjikaze

2. **Shrink the Linux partition**
   - Start a live USB and shrink the partition with GParted
   - If the existing Linux is encrypted, see [Making Room on an Encrypted Disk](#making-room-on-an-encrypted-disk)
   - Leave the freed space **unallocated**. Plan for at least 100 GB; Docker images and dependencies add up quickly

3. **Turn off Secure Boot**
   - Open the UEFI firmware settings and turn off Secure Boot. The exact steps depend on the manufacturer

4. **Install Manjikaze**
   - Follow [Installing Manjikaze Next to Another OS](#installing-manjikaze-next-to-another-os)

5. **Check that both systems start**
   - After installation the computer starts Manjikaze's GRUB by default
   - Start the other distribution through the firmware boot menu
   - To start the other distribution by default, see [Starting Linux by Default](#starting-linux-by-default)

### Install Linux Next to Manjikaze

1. **Make room for the distribution**
   - You need unallocated space on the disk, or a second disk. See [Making Room on an Encrypted Disk](#making-room-on-an-encrypted-disk)

2. **Check encryption support**
   - The Ubuntu Desktop installer (24.04 and later) only offers encryption when it erases the whole disk. Install Ubuntu on a second disk if it must be encrypted
   - For other distributions, check whether their installer can encrypt a partition you create in free space

3. **Install the distribution**
   - Use the manual partitioning option ("Manual installation" in Ubuntu)
   - Create the new partitions in the unallocated space only
   - Use the existing ESP as EFI System Partition, mounted at `/boot/efi`, **without formatting it**
   - Don't touch the Manjikaze LUKS partition

4. **Choose the default**
   - The new distribution makes its own GRUB the default, and its GRUB won't list Manjikaze. Start Manjikaze through the firmware boot menu
   - To start Manjikaze by default again, [fix the boot order](#fixing-the-boot-order)
   - To keep the new distribution as default, see [Starting Linux by Default](#starting-linux-by-default)

### Starting Linux by Default

If you mostly use the other distribution, you don't want to enter the Manjikaze password every time you start it. Instead, make the other distribution's GRUB the default and add a "Manjikaze" entry to its menu:

- The computer starts the other distribution's GRUB, without the Manjikaze password
- Choosing "Manjikaze" in its menu starts Manjikaze's GRUB, which asks for the Manjikaze password as usual

The entry is a *chainload* entry: it doesn't load Manjikaze itself, but starts Manjikaze's bootloader from the ESP. Run these steps **on the other distribution**, not on Manjikaze. Secure Boot must be off, because Manjikaze's bootloader isn't signed.

1. **Find the UUID of the ESP that contains Manjikaze's bootloader**

   ```bash
   lsblk -o NAME,FSTYPE,UUID,MOUNTPOINTS
   ```

   Look for the `vfat` partition and note its UUID, for example `1234-ABCD`.

   - If both systems share one ESP, it is the partition mounted on `/boot/efi`
   - If Manjikaze is on its own disk, use the `vfat` partition on Manjikaze's disk instead. It usually has no mount point

   To check that you have the right partition, look for Manjikaze's bootloader on it. For a shared ESP:

   ```bash
   ls /boot/efi/EFI/Manjaro/grubx64.efi
   ```

2. **Add the entry**

   Create the file `/etc/grub.d/09_manjikaze`. GRUB builds its menu from the scripts in `/etc/grub.d/` in the order of their numbers. The Ubuntu entries come from `10_linux`, so the number `09` puts Manjikaze at the top of the menu. Replace `1234-ABCD` with the UUID from step 1:

   ```bash
   sudo tee /etc/grub.d/09_manjikaze > /dev/null << 'EOF'
   #!/bin/sh
   exec tail -n +3 $0
   menuentry "Manjikaze" {
       insmod part_gpt
       insmod fat
       insmod chain
       search --no-floppy --fs-uuid --set=root 1234-ABCD
       chainloader /EFI/Manjaro/grubx64.efi
   }
   EOF
   sudo chmod +x /etc/grub.d/09_manjikaze
   ```

   The first two lines make the script print everything below them into the GRUB menu. Keep them as they are.

3. **Always show the menu**

   Ubuntu hides its menu when it only finds one operating system. Set these values in `/etc/default/grub`:

   ```bash
   GRUB_TIMEOUT_STYLE=menu
   GRUB_TIMEOUT=-1
   ```

   GRUB then shows the menu at every start and waits until you choose an entry.

4. **Regenerate the GRUB configuration**

   ```bash
   sudo update-grub
   ```

   On distributions without `update-grub`, use `sudo grub-mkconfig -o /boot/grub/grub.cfg`.

5. **Test the entry**

   Reboot and start the other distribution through the firmware boot menu. Choose "Manjikaze" in its GRUB menu and check that Manjikaze asks for its password and starts.

6. **Skip Manjikaze's own menu**

   After you enter the password, Manjikaze's GRUB shows its own menu, so you'd pass through two menus. To start Manjikaze straight away, set these values in `/etc/default/grub` **on Manjikaze**:

   ```bash
   GRUB_DEFAULT=0
   GRUB_TIMEOUT=0
   GRUB_TIMEOUT_STYLE=hidden
   GRUB_DISABLE_OS_PROBER=true
   ```

   `GRUB_DEFAULT=0` always starts the first entry. Manjaro's default, `saved`, starts whichever entry you chose last. Without a visible menu, that could keep you on an older kernel or a fallback entry without you noticing.

   `GRUB_DISABLE_OS_PROBER=true` matters if you enabled `os-prober`. When `os-prober` finds another system, GRUB ignores the hidden menu and shows it for 10 seconds anyway. You don't need it here, because you start the other distribution through its own GRUB.

   Then regenerate its configuration:

   ```bash
   sudo update-grub
   ```

   To reach Manjikaze's menu anyway, for example to choose another kernel or a snapshot, hold `Esc` or `Shift` right after you enter the password. This also applies when you start Manjikaze directly from the firmware boot menu.

7. **Make the distribution the default**

   [Fix the boot order](#fixing-the-boot-order) so the other distribution's entry (for example "ubuntu") comes first.

## Second Manjikaze

Two Manjaro installations use the same bootloader folder (`EFI/Manjaro`) and the same boot entry name ("Manjaro"). `grub-install` removes existing boot entries with the same name, and Manjaro's `install-grub` hook runs `grub-install` again on every GRUB update. Installing the second Manjikaze therefore replaces the first one's boot entry, and every GRUB update on either system can do it again.

Keep the two installations apart with a separate ESP for each:

1. **Install on a second disk if possible**
   - Every disk gets its own ESP, so the two installations can't overwrite each other's files
   - The firmware boot menu usually shows each disk separately and starts its fallback bootloader (`EFI/boot/bootx64.efi`), which Manjaro keeps up to date

2. **On a single disk, create a second ESP**
   - Make room first. See [Making Room on an Encrypted Disk](#making-room-on-an-encrypted-disk)
   - Choose "Manual partitioning" in the installer
   - In the unallocated space, create a 512 MiB `FAT32` partition with mount point `/boot/efi` and the `boot` flag
   - Create the encrypted `ext4` root partition in the remaining space, as described in [Installing Manjikaze Next to Another OS](#installing-manjikaze-next-to-another-os)
   - Don't select the first installation's ESP or LUKS partition

3. **Create a boot entry for each installation**
   - Give each installation its own boot entry with a name that doesn't contain "Manjaro", so `grub-install` won't remove it. For example, from either installation:

   ```bash
   sudo efibootmgr --create --disk /dev/nvme0n1 --part 1 --label "Manjikaze Work" --loader '\EFI\Manjaro\grubx64.efi'
   sudo efibootmgr --create --disk /dev/nvme0n1 --part 4 --label "Manjikaze Test" --loader '\EFI\Manjaro\grubx64.efi'
   ```

   - Replace the disk and partition numbers with those of each ESP. `lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS` shows them
   - After the next GRUB update, check with `efibootmgr` that both entries still exist

4. **Set up the YubiKey without overwriting it**
   - In the Manjikaze menu of the second installation, **skip "Generate Yubikey secret for disk encryption"**. It reprograms YubiKey slot 2, which locks the first installation out of YubiKey unlocking
   - Run "Configure Yubikey as MFA for disk encryption" directly. It uses the secret already on your YubiKey with a new challenge for this installation
   - "Configure Yubikey as MFA for system" is safe to run on both installations
   - If you ever [replace your YubiKey](../security/yubikey.md#replacing-a-faulty-yubikey), both installations keep working, because the new key gets the same secret

## Common Procedures

### Installing Manjikaze Next to Another OS

Follow the [installation guide](installation.md), but use manual partitioning in step 5 (Disk Partitioning) instead of "Erase disk". To overwrite an existing operating system instead of using free space, see [Replacing an Existing Partition](#replacing-an-existing-partition).

1. **Choose "Manual partitioning"**
   - Select the disk to install on
   - Don't use "Erase disk", which removes the existing operating system
   - Calamares also offers "Install alongside", which shrinks a partition for you. We don't recommend it: it can't shrink BitLocker partitions, and manual partitioning shows exactly what will change

2. **Reuse the existing EFI System Partition**
   - Select the existing FAT32 partition with the `boot` or `esp` flag (usually 100–500 MB)
   - Click "Edit", set the mount point to `/boot/efi` and choose **Keep** as content
   - **Never format this partition**. It contains the bootloader of the existing operating system

3. **Create the encrypted Manjikaze partition**
   - Select the unallocated space and click "Create"
   - File system: `ext4`, mount point: `/`
   - Check **Encrypt** and enter your secure password twice

4. **Check the summary**
   - The summary must only mention creating the new partition and mounting the existing ESP
   - If it mentions formatting or deleting any existing partition, go back

5. **Finish the installation**
   - Complete the [Manjaro installation](installation.md#manjaro-installation) and the [Manjikaze installation](installation.md#manjikaze-installation) as usual, including the YubiKey setup
   - Manual partitioning doesn't create swap. See [Adding Swap](#adding-swap) if you want it

### Replacing an Existing Partition

To let Manjikaze take the place of an operating system you no longer need, while keeping another one, use "Replace a partition" instead of steps 1 to 3 above. It overwrites the partition you select, so you don't have to shrink anything first.

1. **Choose "Replace a partition"**
   - Select the partition of the operating system you want to remove. Everything on it is erased
   - Check **Encrypt system** and enter your secure password twice
   - Calamares reuses the existing ESP without formatting it

2. **Check the summary**
   - Only the partition you selected may be marked for formatting. The ESP must only be mounted at `/boot/efi`
   - Check that the file system is `ext4` and that `/boot` is not on a separate unencrypted partition
   - If anything else is formatted or deleted, go back

3. **Finish the installation** as in step 5 above
   - This mode doesn't offer a swap option either. See [Adding Swap](#adding-swap)

### Adding Swap

Only "Erase disk" creates swap. After manual partitioning or "Replace a partition", a swap file on the encrypted root is enough. This example creates 8 GB:

```bash
sudo mkswap -U clear --size 8G --file /swapfile
sudo swapon /swapfile
echo '/swapfile none swap defaults 0 0' | sudo tee -a /etc/fstab
```

Hibernation needs extra resume configuration in the encrypted initramfs and is not supported. Use suspend instead.

### Making Room on an Encrypted Disk

An encrypted Linux installation, such as a standard Manjikaze installation, usually fills the whole disk with one encrypted partition. There are three ways to make room for another operating system:

1. **Use a second disk (recommended)**
   - Install the other operating system on its own disk and leave the encrypted disk untouched
   - You can temporarily disconnect the encrypted disk while installing the other operating system, so the installer can't touch it

2. **Reinstall Manjikaze (recommended for a single disk)**
   - Manjikaze is designed to be reproduced with one command, so a reinstall is usually less work than resizing an encrypted partition
   - Back up your home directory and secrets, install the other operating system first, then install Manjikaze next to [Windows](#install-manjikaze-next-to-windows) or [Linux](#install-manjikaze-next-to-linux)

3. **Shrink the encrypted partition (advanced)**
   - This means shrinking three layers in the right order from a live USB: the ext4 file system, then the LUKS container, then the partition. A mistake in the sizes destroys the data
   - We don't support this procedure. If you do it anyway, make a full backup and a LUKS header backup (`cryptsetup luksHeaderBackup`) first

### Fixing the Boot Order

The firmware boot order decides which bootloader starts by default. Use it to put Manjikaze back in front after another operating system has taken over, or to make the other operating system the default. You can run these commands on any Linux installation on the computer.

::: warning BitLocker
A changed boot order can make Windows ask for the BitLocker recovery key. Suspend BitLocker first, as in [Install Manjikaze Next to Windows](#install-manjikaze-next-to-windows).
:::

1. **List the boot entries**

   ```bash
   efibootmgr
   ```

   The output looks like this:

   ```text
   BootCurrent: 0000
   BootOrder: 0000,0001,0002
   Boot0000* Manjaro
   Boot0001* Windows Boot Manager
   Boot0002* UEFI: USB Drive
   ```

   `BootOrder` is the order in which the firmware tries the entries. The number in `Boot0001` is the entry number. In this example Manjikaze ("Manjaro") starts first. Ubuntu's entry is called "ubuntu".

2. **Set the new order**

   Give the entry numbers in the new order. To start Windows first in the example above:

   ```bash
   sudo efibootmgr --bootorder 0001,0000,0002
   ```

   Run `efibootmgr` again to check the new `BootOrder`.

You can also change the order in the UEFI firmware settings. If the Manjikaze entry is missing entirely, follow the Manjaro guide to [restore the GRUB bootloader](https://wiki.manjaro.org/index.php/Restore_the_GRUB_Bootloader).

## Further Reading

- [Calamares: Deploy LUKS](https://github.com/calamares/calamares/wiki/Deploy-LUKS) - How Calamares sets up GRUB with an encrypted `/boot`
- [Manjaro forum: LUKS password prompt before GRUB](https://forum.manjaro.org/t/single-luks-password-prompt-before-grub-loads-preventing-easy-dual-boot-into-windows/85711) - Why the password is asked before the boot menu
- [Manjaro forum: install-grub](https://forum.manjaro.org/t/install-grub-a-new-way-to-keep-your-efi-mbr-in-sync-with-grub-package/154000) - The hook that reinstalls GRUB on updates
- [Manjaro forum: os-prober disabled by default](https://forum.manjaro.org/t/warning-os-prober-will-not-be-executed-to-detect-other-bootable-partitions/57849/2)
- [Ubuntu bug 1568050](https://bugs.launchpad.net/ubuntu/+source/grub2/+bug/1568050) - `grub-install` removes boot entries with the same name
- [Ubuntu Discourse: encryption only with full disk](https://discourse.ubuntu.com/t/24-04-disk-encryption-not-available-during-install-if-using-a-partition-and-not-full-disk/55238)
- [Microsoft: BitLocker recovery known issues](https://learn.microsoft.com/en-us/troubleshoot/windows-client/windows-security/bitlocker-recovery-known-issues)
- [Manjaro Wiki: Restore the GRUB Bootloader](https://wiki.manjaro.org/index.php/Restore_the_GRUB_Bootloader)
