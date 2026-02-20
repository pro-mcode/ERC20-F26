// SPDX-License-Identifier: MIT
pragma solidity ^0.8.33;

contract CustomToken {

    error NotOwner();
    error ZeroAddress();
    error InsufficientBalance(uint256 available, uint256 required);

    mapping (address => uint256) private s_balances;

    function name() public pure returns (string memory) {
        return "CustomToken";
    }

    function symbol() public pure returns (string memory) {
        return "CTK";
    }

    function decimals() public pure returns (uint8) {
        return 18;
    }

    function totalSupply() public pure returns (uint256) {
        return 100 ether; // 1000000000000000000
    }

    function balanceOf(address _owner) public view returns (uint256) {
        return s_balances[_owner];
    }

    function transfer(address _to, uint256 _value) public returns (bool success) {
        address sender = msg.sender;

        if (msg.sender != sender) revert NotOwner();
        if (_to == address(0)) revert ZeroAddress();
        if (balanceOf(sender) < _value) revert InsufficientBalance(balanceOf(sender), _value);

        // require(_to != address(0), "ERC20: transfer to the zero address");
        // require(_value <= s_balances[sender], "ERC20: transfer amount exceeds balance");
        
        s_balances[msg.sender] -= _value;
        s_balances[_to] += _value;

        return true;
    }
}
