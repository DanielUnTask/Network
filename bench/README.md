# Benchmarks

Network against [Warp](https://github.com/imezx/Warp) 1.1.0-pre8 and [ByteNet-Max](https://github.com/Elitriare/ByteNet-Max) 1.0.0, sending from the server to one client in a Studio playtest.

Time per message in microseconds, median of 5 rounds with the range in parentheses. Lower is better.

| Scenario | Library | Send (us) | Receive (us) | Bytes |
|---|---|---:|---:|---:|
| Small | Network | **1.26** (1.14-1.34) | 1.73 (1.68-1.79) | 24.0 |
| Small | Warp | 1.28 (1.23-1.47) | 1.49 (1.39-1.65) | **23.0** |
| Small | ByteNet-Max | 14.03 (11.81-15.16) | **1.48** (1.34-1.53) | 24.0 |
| Text | Network | **1.56** (1.46-1.74) | 2.06 (1.98-2.45) | 205.0 |
| Text | Warp | 3.01 (2.51-3.39) | 2.81 (2.67-3.30) | **203.0** |
| Text | ByteNet-Max | 14.29 (12.92-15.54) | **1.79** (1.47-1.83) | **203.0** |
| Booleans | Network | **4.04** (3.78-4.12) | **5.12** (4.86-5.59) | 16.0 |
| Booleans | Warp | 4.09 (3.97-4.35) | 6.05 (5.38-6.09) | **15.0** |
| Booleans | ByteNet-Max | 6.90 (6.22-7.05) | 7.98 (7.93-8.65) | 103.0 |
| Entities | Network | **19.95** (18.98-22.53) | **20.98** (19.55-26.57) | 754.0 |
| Entities | Warp | 27.61 (26.68-29.62) | 28.84 (24.58-30.51) | **752.0** |
| Entities | ByteNet-Max | 23.76 (21.78-27.26) | 21.15 (19.38-28.54) | 753.0 |
| Untyped | Network | 6.61 (6.30-6.94) | 4.99 (4.48-5.40) | 57.9 |
| Untyped | Warp | **5.07** (4.75-5.30) | **3.54** (3.04-3.94) | **52.0** |

Network uses Signal 0.1.10. When the ranges overlap, consider it a tie.

## Scenarios

| Name | Message | Per frame |
|---|---|---:|
| Small | struct with a u8, an 8 character string and a Vector3 | 200 |
| Text | 200 character string | 100 |
| Booleans | array of 100 booleans | 100 |
| Entities | array of 50 structs with a u16, a u8 and a Vector3 | 20 |
| Untyped | nested table without a schema. ByteNet-Max does not encode these | 50 |

Every library uses the same schema with 32-bit vectors, and 64 different payloads are rotated.

## What is measured

- **Send:** the fire calls plus the flush of the frame. The flush timer reads 22.6 us per frame when nothing is sent, which adds 0.1 to 1.1 us per message to all libraries equally.
- **Receive:** from the arrival of the packet until all callbacks have run.
- **Bytes:** length of the received buffers divided by the messages. Roblox compresses buffers afterwards, and Warp prepares its data for that, so real bandwidth can be different.

The first message of each run is compared with the original, and a run fails if any message is missing. Studio is not a live server, use these numbers to compare libraries only.

`elitriare/bytenet-max@1.0.0` cannot be required because one of its files has the wrong name, so `elentium/bytenet-max@1.0.1` is used. It is the same code with that file renamed.

## Run it

From the root of the repository, after the setup in the main README:

```sh
cd bench && wally install && cd ..
rojo build bench.project.json -o bench.rbxl
```

Play `bench.rbxl` and wait about 30 seconds, the table is printed in the output.
