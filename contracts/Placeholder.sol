// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

// Privremeni ugovor dok ne izaberemo temu. Brisemo ga kad napisemo pravi.
contract Placeholder {
    event ValueChanged(uint256 newValue);

    uint256 public value;

    function setValue(uint256 newValue) external {
        value = newValue;
        emit ValueChanged(newValue);
    }
}
