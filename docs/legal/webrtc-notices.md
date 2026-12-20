# Shipping the WebRTC add-on: what goes with it

Legal, 2026-12-20 (RL-428), for LR-030. `godot-extension-webrtc_native.zip`, release 1.2.2-stable from godotengine's GitHub (37,011,928 bytes). Read from public pages and, since RL-436, Netcode's listing of the zip. A screen, not legal advice.

## What shipping it needs

1. **NOTICES.txt beside the program holds the block below, followed by the full license texts**: MPL 2.0, Apache 2.0, MIT, and the BSD text of libsrtp and usrsctp. Each text comes from the library's own license file at the pinned version. The licenses screen at least points to NOTICES.txt.
2. **For the two MPL libraries, the source links are enough.** No written offer is needed. The links must keep working; if one dies, we send that source ourselves when asked. Changing none of their files keeps it at that.
3. Mbed TLS is offered under Apache 2.0 **or** GPL 2.0 or later. We take **Apache 2.0** and say so. If its source has a NOTICE file, that goes in too.
4. Tools records the zip's size and checksum, lists what is inside, keeps any license file that comes with it beside ours, and tells Legal if anything inside is not in the list below.

## The block for NOTICES.txt

> **Online play: the WebRTC add-on.** The files below are separate components under their own licenses. Nothing in this game's terms limits your rights in them.
>
> - webrtc-native 1.2.2: MIT License. Copyright (c) 2018 Godot Engine. Source: https://github.com/godotengine/webrtc-native/tree/1.2.2-stable
> - godot-cpp: MIT License. Copyright (c) 2017-present Godot Engine contributors. Source: https://github.com/godotengine/godot-cpp/tree/507ed9d840c01a3c5b2a39af8bb4000bfac30bf5
> - libdatachannel 0.24.6: Mozilla Public License 2.0. Copyright Paul-Louis Ageneau and contributors. Source code: https://github.com/paullouisageneau/libdatachannel/tree/6b1e2e620f1e37f0eafeee702eaea0043cb305fd
> - libjuice 1.7.4: Mozilla Public License 2.0. Copyright Paul-Louis Ageneau and contributors. Source code: https://github.com/paullouisageneau/libjuice/tree/b89c792e3612faf2f12cf35bcc56857313a06be3
> - Mbed TLS 3.6.7: Apache License 2.0. Copyright The Mbed TLS Contributors. Source: https://github.com/Mbed-TLS/mbedtls/tree/068ff080b369adfac81509f9b57b2afabaf82dc5
> - libsrtp 2.8.0: BSD 3-Clause. Copyright (c) 2001-2017 Cisco Systems, Inc. Source: https://github.com/cisco/libsrtp/tree/24b3bf8f19b6f5ab4cd2bcceb4f4064efca86fd5
> - usrsctp: BSD 3-Clause. Copyright (c) 2015, Randall Stewart and Michael Tuexen. Source: https://github.com/paullouisageneau/usrsctp/tree/fec583d54493f879d2ae44a743423bf8a04371ab
> - plog: MIT License. Copyright (c) 2022 Sergey Podobry. Source: https://github.com/SergiusTheBest/plog/tree/94899e0b926ac1b0f4750bfbd495167b4a6ae9ef

## Checked against the real zip (2026-12-20, RL-436)

Netcode opened it: size and checksum match the release (sha256 `98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5`), seven license files, nothing outside the list above.

- **godot-cpp has no license file in the zip.** Tools adds its MIT text, word for word, from [LICENSE.md at the pinned commit](https://raw.githubusercontent.com/godotengine/godot-cpp/507ed9d840c01a3c5b2a39af8bb4000bfac30bf5/LICENSE.md), whose copyright line is the one in the block.
- **Mbed TLS needs nothing more.** There is no NOTICE file. Ship its license file as published; the block already says we take it under Apache 2.0.
- **The two MPL files need nothing more.** The bare license text is right, and the block carries the names and the source links. Their source headers at the pinned commits read "Copyright (c) 2019 Paul-Louis Ageneau" (libdatachannel, `rtc.hpp`) and "Copyright (c) 2020-2022 Paul-Louis Ageneau" (libjuice, `juice.h`).
- **Fetched by the build, not committed: all right.** From the official release address, size and checksum checked before unpacking, the build stopping on a mismatch; the license texts travel with the libraries into every package; no CI artifact holds the libraries without them.

## Sources (read 2026-12-20)

- [webrtc-native at 1.2.2-stable](https://github.com/godotengine/webrtc-native/tree/1.2.2-stable) and its third-party list
- [libdatachannel 0.24.6](https://github.com/paullouisageneau/libdatachannel/tree/v0.24.6)
- [Mbed TLS 3.6.7 license](https://github.com/Mbed-TLS/mbedtls/blob/v3.6.7/LICENSE)
