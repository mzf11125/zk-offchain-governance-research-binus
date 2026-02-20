// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title IExecutor
/// @notice Interface for execution modules
interface IExecutor {
    function execute(bytes calldata data) external payable;
}

/// @title TreasuryExecutor
/// @notice Handles ETH and ERC20 transfers
contract TreasuryExecutor is IExecutor {
    address public governance;
    
    event Transfer(address indexed to, uint256 amount, address token);
    
    modifier onlyGovernance() {
        require(msg.sender == governance, "Only governance");
        _;
    }
    
    constructor(address _governance) {
        governance = _governance;
    }
    
    function execute(bytes calldata data) external payable onlyGovernance {
        (address to, uint256 amount, address token) = abi.decode(data, (address, uint256, address));
        
        if (token == address(0)) {
            // ETH transfer
            (bool success, ) = to.call{value: amount}("");
            require(success, "ETH transfer failed");
        } else {
            // ERC20 transfer
            (bool success, ) = token.call(
                abi.encodeWithSignature("transfer(address,uint256)", to, amount)
            );
            require(success, "Token transfer failed");
        }
        
        emit Transfer(to, amount, token);
    }
    
    receive() external payable {}
}

/// @title ParameterExecutor
/// @notice Updates contract parameters
contract ParameterExecutor is IExecutor {
    address public governance;
    mapping(bytes32 => uint256) public parameters;
    
    event ParameterUpdated(bytes32 indexed key, uint256 value);
    
    modifier onlyGovernance() {
        require(msg.sender == governance, "Only governance");
        _;
    }
    
    constructor(address _governance) {
        governance = _governance;
    }
    
    function execute(bytes calldata data) external payable onlyGovernance {
        (bytes32 key, uint256 value) = abi.decode(data, (bytes32, uint256));
        parameters[key] = value;
        emit ParameterUpdated(key, value);
    }
}

/// @title UpgradeExecutor
/// @notice Handles contract upgrades via proxy pattern
contract UpgradeExecutor is IExecutor {
    address public governance;
    address public proxyAdmin;
    
    event Upgraded(address indexed proxy, address indexed implementation);
    
    modifier onlyGovernance() {
        require(msg.sender == governance, "Only governance");
        _;
    }
    
    constructor(address _governance, address _proxyAdmin) {
        governance = _governance;
        proxyAdmin = _proxyAdmin;
    }
    
    function execute(bytes calldata data) external payable onlyGovernance {
        (address proxy, address implementation) = abi.decode(data, (address, address));
        
        (bool success, ) = proxyAdmin.call(
            abi.encodeWithSignature("upgrade(address,address)", proxy, implementation)
        );
        require(success, "Upgrade failed");
        
        emit Upgraded(proxy, implementation);
    }
}
