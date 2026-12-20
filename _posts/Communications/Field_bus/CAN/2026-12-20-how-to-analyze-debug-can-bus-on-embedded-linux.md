---
title: How to Perform basic CAN Bus Analysis and Debugging on Embedded Linux (can-utils)
description: Know how to set-up SocketCAN framework to manage CAN protocol on Linux.
# author:
# authors:
date: 2026-12-20 15:27:37 +0100
# last_modified_at: 2026-12-20 15:27:37 +0100
categories: [Field bus, Communication]
tags: [how to, can, canopen]  # TAG names should always be lowercase
toc: true  # (Table of Contents) The default value is on _config.yml
pin: false
math: false
mermaid: false
comments: false
image:
  path: /assets/img/field_bus_communication/can/socket-can_logo.png
  # lqip:
  alt: SocketCAN logo
---

## Table of content

- [Table of content](#table-of-content)
- [Set-up a CAN interface](#set-up-a-can-interface)
  - [Installation](#installation)
  - [Detect the CAN device](#detect-the-can-device)
  - [Start CAN interface (SocketCAN)](#start-can-interface-socketcan)
  - [Test can interface](#test-can-interface)
- [\[Optional\] Virtual CAN: Off-line sandbox](#optional-virtual-can-off-line-sandbox)
  - [Test vcan interface](#test-vcan-interface)
- [Most useful commands of `can-utils`](#most-useful-commands-of-can-utils)
  - [`candump`: Display, filter and log CAN data to files](#candump-display-filter-and-log-can-data-to-files)
    - [Display CAN error frames](#display-can-error-frames)
  - [`cansniffer`: Display CAN data content differences](#cansniffer-display-can-data-content-differences)
  - [`canbusload`: Calculate and display the CAN busload](#canbusload-calculate-and-display-the-can-busload)
  - [`cansend`: Send a single frame](#cansend-send-a-single-frame)
- [References](#references)
- [Tools](#tools)

>Disclaimer! This tutorial is based on:
>
>- Debian 12
>- Linux kernel 6.12.34
>- can-utils v2020.02.04
{: .prompt-warning }

## Set-up a CAN interface

### Installation

```shell
sudo modprobe can # Load kernel module responsible for the can network
sudo modprobe can-raw

sudo apt install can-utils # Tools to manage CAN bus
```

>If you don't have modprobe installed execute `sudo apt install kmod`
{: .prompt-tip }

Or directly from github repository:

```shell
git clone https://github.com/linux-can/can-utils.git
cd can-utils
./autogen.sh
./configure
make
make install # with root privileges
```

### Detect the CAN device

There are a lot of options to [connect a `SocketCAN` to Linux](https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/drivers/net/can){:target="_blank"}. On this guide I am going to use USB-CAN converter that is very easy. So connect USB-CAN device to the PC (In my case I use a [PCAN-USB](https://www.peak-system.com/PCAN-USB.199.0.html?&L=1){:target="_blank"}), and check if the device is recognize:

```shell
lsusb
```

On the output you should see something like this:

```shell
[...]
Bus 001 Device 005: ID 0c72:000c PEAK System PCAN-USB
[...]
```

### Start CAN interface (SocketCAN)

Since **SocketCAN is network interface**, you can use `ip` command to check the status of CAN bus:

```shell
ip a
```

Output:

```shell
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 16436 qdisc noqueue state UNKNOWN group default
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc pfifo_fast state UP group default qlen 1000
    link/ether 2c:f0:84:0e:fc:8d brd ff:ff:ff:ff:ff:ff
    inet 192.168.1.60/24 brd 192.168.1.255 scope global eth0
3: can0: <NOARP,ECHO> mtu 16 qdisc noop state DOWN group default qlen 10
    link/can
```

Now that you know CAN interface name, check its configuration:

```shell
ip -d link show can0
```

Output:

```shell
3: can0: <NOARP,ECHO> mtu 16 qdisc noop state DOWN mode DEFAULT group default qlen 10
    link/can  promiscuity 0  allmulti 0 minmtu 0 maxmtu 0
    can state STOPPED (berr-counter tx 0 rx 0) restart-ms 0
          pcan_usb: tseg1 1..16 tseg2 1..8 sjw 1..4 brp 1..64 brp_inc 1
          clock 8000000 numtxqueues 1 numrxqueues 1 gso_max_size 65536 gso_max_segs 65535 tso_max_size 65536 tso_max_segs 65535 gro_max_size 65536 parentbus usb parentdev 1-1.3:1.0
```

> If this is the first time you run the CAN interface on the USB socket, you need to add the `bitrate` argument to CAN. If you don't do that and try to up CAN interface, you will have this error: `RTNETLINK answers: Invalid argument`.
{: .prompt-warning }

To set/change the `bitrate` of a CAN interface execute this command; `ip link set <your_can_socket> type can bitrate <your_bitrate>`. For example:

```shell
sudo ip link set can0 type can bitrate 250000
```

Now if you run `ip -d link show can0` you can see that `bitrate` and `tq` added on interface parameters:

```shell
3: can0: <NOARP,ECHO> mtu 16 qdisc noop state DOWN mode DEFAULT group default qlen 10
    link/can  promiscuity 0  allmulti 0 minmtu 0 maxmtu 0
    can state STOPPED (berr-counter tx 0 rx 0) restart-ms 0
          bitrate 500000 sample-point 0.875
          tq 125 prop-seg 6 phase-seg1 7 phase-seg2 2 sjw 1 brp 1
          pcan_usb: tseg1 1..16 tseg2 1..8 sjw 1..4 brp 1..64 brp_inc 1
          clock 8000000 numtxqueues 1 numrxqueues 1 gso_max_size 65536 gso_max_segs 65535 tso_max_size 65536 tso_max_segs 65535 gro_max_size 65536 parentbus usb parentdev 1-1.5:1.0
```

Finally, up the interface:

```shell
sudo ip link set up can0
```

Test if CAN is UP → `ip a`:

```shell
3: can0: <NOARP,UP,LOWER_UP,ECHO> mtu 16 qdisc pfifo_fast state UP group default qlen 10
  link/can
```

### Test can interface

Execute `candump can0`.

>If there isn't any CAN device connected on the bus, it is normal that there is no messages as a return.
{: .prompt-info }

## [Optional] Virtual CAN: Off-line sandbox

Used to emulate a CAN bus on your PC. You need to **add vcan** interface on the PC's network interfaces:

```shell
sudo modprobe vcan # Load kernel module responsible for the virtual can network
sudo ip link add dev vcan0 type vcan # Add vcan interface
```

Now you will see the new interface:

```shell
ip link
```

Output:

```shell
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 16436 qdisc noqueue state UNKNOWN group default
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc pfifo_fast state UP group default qlen 1000
    link/ether 2c:f0:84:0e:fc:8d brd ff:ff:ff:ff:ff:ff
3: can0: <NOARP,ECHO> mtu 16 qdisc noop state DOWN group default qlen 10
    link/can
4: vcan0: <NOARP> mtu 72 qdisc noop state DOWN mode DEFAULT group default qlen 1000
    link/can
```

Note that its initial status is `DOWN`, to **set it up** do:

```shell
sudo ip link set up vcan0
```

Check the virtual interface `ip link`. Output:

```shell
4: vcan0: <NOARP,UP,LOWER_UP> mtu 72 qdisc noqueue state UNKNOWN mode DEFAULT group default qlen 1000
    link/can
```

Now to can start transmitting/receiving CAN frames on your own PC without external hardware.

>Note that as this is a virtual CAN interface you don't need to set a bitrate.
{: .prompt-info }

### Test vcan interface

To test this, open two terminal; on one launch `candump` to sniff the virtual bus; and on the other with `cansend` send CAN telegrams. If on sniffer terminal you see sended telegrams the virtual interface is working.

![Virtual CAN: Off-line sandbox on terminal](/assets/img/field_bus_communication/can/can-utils_vcan_sandbox.png)

## Most useful commands of `can-utils`

### `candump`: Display, filter and log CAN data to files

The basic use of this command is to view the RAW data on a CAN bus. The very simple use of this is:

```shell
candump <can_interface>
```

![candump](/assets/img/field_bus_communication/can/can-utils_candump_output.png)

With a mask to filter frames and get only what you need:

```shell
candump <can_interface>,<can_id>:<filter>,<can_id>:<filter>,etc
```

![candump with mask](/assets/img/field_bus_communication/can/can-utils_candump_output_mask.png)

>How the filter works:
>
>The idea is to compare the two values `(received_can_id & mask) == (can_id & mask)`
>
>can_id = 0x123 = 0b100100011
>
>mask   = 0x7FF = 0b111111111 → compare every ID bit
>
>(received_can_id & 0x7FF) == (0x123 & 0x7FF)
>
>This means only frames whose ID exactly equals `0x123` will match.
{: .prompt-info }

#### Display CAN error frames

On Linux SocketCAN, error frames are **disabled by default**. To enable it `berr-reporting` parameter must be switch on.

```shell
sudo ip link set can0 type can bitrate 250000 berr-reporting on
```

On my case, this feature isn't supported so my output is:

```shell
RTNETLINK answers: Operation not supported
```

>Why this happen to me:
>
>- Some CAN interfaces (especially USB adapters like *PCAN-USB*) don’t implement hardware error reporting in the driver.
>- In such cases, Linux’s SocketCAN stack can’t deliver error frames to `candump`.
>- Without driver-level support, no `can-utils` option will make error frames appear.
{: .prompt-info }

If on yours case this feature is supported you can use `-e` to show frame errors:

```shell
candump -e can0
```

### `cansniffer`: Display CAN data content differences

Real-time CAN bus monitor with change detection. It aggregates traffic by CAN ID and only updates your screen when data changes for each ID. Basic command:

```shell
cansniffer <can_interface>
```

At first all frames appear:

![cansniffer output](/assets/img/field_bus_communication/can/can-utils_cansniffer.png)

And then only show the frame that change on time:

![cansniffer output with delay](/assets/img/field_bus_communication/can/can-utils_cansniffer_delay.png)

### `canbusload`: Calculate and display the CAN busload

Measuring and displaying CAN bus utilization in real-time. Basic command:

```shell
canbusload <bitrate> [interface[@interval]]
```

![canbusload output](/assets/img/field_bus_communication/can/can-utils_canbusload.png)

### `cansend`: Send a single frame

Manually send a single CAN frame on a SocketCAN interface. Basic command:

```shell
cansend <interface> <frame_spec>
```

![cansend output](/assets/img/field_bus_communication/can/can-utils_cansend.png)

## References

- [can-utils website](https://github.com/linux-can/can-utils){:target="_blank"}
- [SocketCAN - Linux kernel doc](https://www.kernel.org/doc/html/latest/networking/can.html){:target="_blank"}
- [Setting up SocketCAN on Linux](https://dokkev.github.io/socketcan/){:target="_blank"}

## Tools

- Software:
  - [SavvyCAN: QT based cross platform canbus tool](https://www.savvycan.com/){:target="_blank"} / [Github](https://github.com/collin80/SavvyCAN){:target="_blank"}
- Hardware:
  - For development purposes:
    - [USB-CAN converter for Raspberry pi](https://www.amazon.com/dp/B07P9JGXXB?psc=1&ref=ppx_yo2ov_dt_b_product_details){:target="_blank"}
  - For Industrial purposes:
    - [PCAN-USB](https://www.peak-system.com/PCAN-USB.199.0.html?&L=1){:target="_blank"} / [GUI for Windows](https://www.peak-system.com/PCAN-Diag-2.231.0.html?L=1){:target="_blank"}
    - [Interfaces with USB and Ethernet for CAN / CAN FD / CAN XL, LIN, K-Line, J1708 and IO](https://www.vector.com/int/en/products/products-a-z/hardware/network-interfaces/vn16xx/#c348249){:target="_blank"} / [CANoe](https://www.vector.com/int/en/products/products-a-z/software/canoe/){:target="_blank"}
    - [Kvaser Leaf Light v2](https://kvaser.com/product/kvaser-leaf-light-hs-v2/){:target="_blank"}
