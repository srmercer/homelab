# Troubleshooting Log

Real problems from building and running this lab, written up the way I'd write
an incident note: symptom → diagnosis → fix → lesson.

---

## 1. Server never came back after adding RAM
**Symptom:** After adding an 8 GB stick, the server's fans ran at full speed, the
power light was solid, there was no video and it never joined the network.
**Diagnosis:** The server (HP Z420, Xeon E5) was running **DDR3 ECC unbuffered** memory.
The new stick was **PC3-12800U non-ECC** desktop memory. ECC and non-ECC can't be mixed
on this platform, so the board failed memory training.
**Fix:** Removed the stick. After boot, confirmed with `dmesg | grep -i edac` that the
EDAC memory controller (`mc0`) was loaded again, meaning ECC was active.
**Lesson:** Check the memory type (ECC/non-ECC, unbuffered/registered) against the
platform before buying. Wrote an upgrade plan: 4 × 8 GB DDR3 ECC **Registered**, replacing
the existing sticks rather than mixing.

## 2. SSH key rejected even though it was in `authorized_keys`
**Symptom:** A new laptop's key still prompted for a password.
**Diagnosis:** `cat -A ~/.ssh/authorized_keys` showed `M-oM-;M-?ssh-ed25519 ...` on that line:
a **UTF-8 byte-order mark** added when the key was piped from Windows PowerShell 5.1,
plus a trailing `^M` (CRLF). sshd didn't recognise the line.
**Fix:** Backed up the file, then `sed -i '2s/^\xEF\xBB\xBF//; 2s/\r$//' ~/.ssh/authorized_keys`.
The login worked right away.
**Lesson:** Moving text between Windows and Linux can add invisible bytes. `cat -A` shows them.

## 3. A remote `sed` command deleted the wrong character
**Symptom:** After cleaning line endings over SSH, a container came up named
`immich_..._serve` (missing its final `r`).
**Diagnosis:** PowerShell passed `s/\r$//` to the remote shell as `s/r$//`, which
deleted every trailing letter **r** instead of carriage returns.
**Fix:** Re-uploaded the original file and recreated the container. Since then, I
write multi-step remote commands as a script file, copy it with `scp` and run it
with `bash script.sh`, so no quotes or escapes get lost on the way.
**Lesson:** Watch how many layers of quoting a command passes through. When in doubt, use a script file.

## 4. USB backup drive kept failing
**Symptom:** Copying photos to a no-brand USB stick failed partway through, twice.
**Diagnosis:** `dmesg` showed I/O errors followed by USB disconnects. Moving it to a
rear (direct motherboard) port didn't help, so the problem was the stick, not the port.
**Fix:** Replaced the stick. After copying, unmounted and remounted it and compared every
file byte-for-byte against the source: 0 differences.
**Lesson:** A backup isn't real until you've read it back and checked it. Cheap storage can fail without warning.

## 5. ML jobs failed on the second photo server
**Symptom:** A handful of Smart Search and Face Detection jobs failed during the
second instance's first big upload.
**Diagnosis:** The shared ML container was still loading its models (and the
server was short on RAM) when the first jobs arrived, so they timed out.
**Fix:** Once the upload finished, re-queued only the failed and missing items from
Administration → Jobs → **Missing**. Queue-based jobs can be retried on their own
without redoing the rest.
**Lesson:** Background job queues make failures recoverable. Retry after the cause
(here, load) has passed.
