// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {BaseLocker} from "./BaseLocker.sol";

/// @dev Minimal Foundry cheatcode interface, so the test suite runs
/// without forge-std as a submodule.
interface Vm {
    function prank(address msgSender) external;
    function startPrank(address msgSender) external;
    function stopPrank() external;
    function warp(uint256 newTimestamp) external;
    function expectRevert(bytes4 revertData) external;
}

contract MockERC20 {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

contract BaseLockerTest {
    Vm constant vm = Vm(0x7109709ECfa91a80626fF3989D68f67F5b1DD12D);

    uint256 constant AMOUNT = 100e18;
    uint256 constant START_BALANCE = 1_000e18;
    uint256 constant USDC_START = 100e6;

    MockERC20 token;
    MockERC20 usdc;
    BaseLocker locker;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address feeRecipient = address(0xFEE);

    function setUp() public {
        token = new MockERC20();
        usdc = new MockERC20();
        locker = new BaseLocker(address(usdc), feeRecipient);
        token.mint(alice, START_BALANCE);
        usdc.mint(alice, USDC_START);
        vm.startPrank(alice);
        token.approve(address(locker), type(uint256).max);
        usdc.approve(address(locker), type(uint256).max);
        vm.stopPrank();
    }

    function _lock(uint256 unlockTime) internal returns (uint256 id) {
        vm.prank(alice);
        id = locker.lock(address(token), AMOUNT, unlockTime);
    }

    function assertEq(uint256 a, uint256 b) internal pure {
        require(a == b, "assertEq failed");
    }

    function test_lockAndWithdraw() public {
        uint256 unlockTime = block.timestamp + 1 days;
        uint256 id = _lock(unlockTime);
        assertEq(id, 0);
        assertEq(locker.lockCount(), 1);
        assertEq(token.balanceOf(address(locker)), AMOUNT);
        assertEq(token.balanceOf(alice), START_BALANCE - AMOUNT);
        // The 5 USDC fee went to the fee recipient.
        assertEq(usdc.balanceOf(feeRecipient), locker.FEE());
        assertEq(usdc.balanceOf(alice), USDC_START - locker.FEE());
        vm.warp(unlockTime);
        vm.prank(alice);
        locker.withdraw(id);
        assertEq(token.balanceOf(alice), START_BALANCE);
        assertEq(token.balanceOf(address(locker)), 0);
        // A second withdraw reverts.
        vm.startPrank(alice);
        vm.expectRevert(BaseLocker.Done.selector);
        locker.withdraw(id);
        vm.stopPrank();
    }

    function test_lockUsdcToken() public {
        // Locking USDC itself works: the fee is paid in USDC, not taken
        // from the locked amount beyond the separate fee transfer.
        vm.prank(alice);
        uint256 id = locker.lock(address(usdc), 10e6, block.timestamp + 1 days);
        assertEq(usdc.balanceOf(address(locker)), 10e6);
        assertEq(usdc.balanceOf(feeRecipient), locker.FEE());
        vm.warp(block.timestamp + 1 days);
        vm.prank(alice);
        locker.withdraw(id);
        assertEq(usdc.balanceOf(alice), USDC_START - locker.FEE());
    }

    function test_lockOtherTokenFeeInUsdc() public {
        uint256 id = _lock(block.timestamp + 1 days);
        // The fee is paid in USDC, not taken from the locked token.
        assertEq(token.balanceOf(feeRecipient), 0);
        assertEq(token.balanceOf(address(locker)), AMOUNT);
        vm.warp(block.timestamp + 1 days);
        vm.prank(alice);
        locker.withdraw(id);
        assertEq(token.balanceOf(alice), START_BALANCE);
    }

    function test_withdrawTooEarlyReverts() public {
        uint256 id = _lock(block.timestamp + 1 days);
        vm.startPrank(alice);
        vm.expectRevert(BaseLocker.TooEarly.selector);
        locker.withdraw(id);
        vm.stopPrank();
        // A non-owner cannot withdraw even after maturity.
        vm.warp(block.timestamp + 2 days);
        vm.startPrank(bob);
        vm.expectRevert(BaseLocker.NotOwner.selector);
        locker.withdraw(id);
        vm.stopPrank();
    }

    function test_extend() public {
        uint256 unlockTime = block.timestamp + 1 days;
        uint256 newTime = unlockTime + 7 days;
        uint256 id = _lock(unlockTime);
        vm.prank(alice);
        locker.extend(id, newTime);
        (,,, uint256 storedUnlock,) = locker.locks(id);
        assertEq(storedUnlock, newTime);
        // Extending to an earlier or equal time reverts.
        vm.startPrank(alice);
        vm.expectRevert(BaseLocker.BadInput.selector);
        locker.extend(id, newTime);
        vm.stopPrank();
        // Still locked at the original unlock time.
        vm.warp(unlockTime);
        vm.startPrank(alice);
        vm.expectRevert(BaseLocker.TooEarly.selector);
        locker.withdraw(id);
        vm.stopPrank();
        vm.warp(newTime);
        vm.prank(alice);
        locker.withdraw(id);
        assertEq(token.balanceOf(alice), START_BALANCE);
    }

    function test_badInputReverts() public {
        vm.startPrank(alice);
        vm.expectRevert(BaseLocker.BadInput.selector);
        locker.lock(address(token), 0, block.timestamp + 1 days);
        vm.expectRevert(BaseLocker.BadInput.selector);
        locker.lock(address(0), AMOUNT, block.timestamp + 1 days);
        vm.expectRevert(BaseLocker.BadInput.selector);
        locker.lock(address(token), AMOUNT, block.timestamp);
        vm.stopPrank();
        assertEq(locker.lockCount(), 0);
        assertEq(usdc.balanceOf(feeRecipient), 0);
    }
}
