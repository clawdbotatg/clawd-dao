// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDDAO.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDDAOTest is Test {
    CLAWDDAO public dao;
    MockCLAWD public clawd;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;

    function setUp() public {
        clawd = new MockCLAWD();
        dao = new CLAWDDAO(address(clawd));
        clawd.transfer(alice, 1e24);
        clawd.transfer(bob, 1e24);
        vm.prank(alice); clawd.approve(address(dao), type(uint256).max);
        vm.prank(bob); clawd.approve(address(dao), type(uint256).max);
        vm.warp(1000);
    }

    function test_Propose() public {
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); uint256 id = dao.propose("Fund Clawd", "Give CLAWD to Clawd");
        assertEq(id, 0);
        assertEq(clawd.balanceOf(DEAD), deadBefore + 1000 * 1e18);
    }

    function test_Vote() public {
        vm.prank(alice); dao.propose("Test", "Test desc");
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(bob); dao.vote(0, true);
        assertEq(clawd.balanceOf(DEAD), deadBefore + 100 * 1e18);
        assertEq(dao.totalVotes(), 1);
    }

    function test_RevertDoubleVote() public {
        vm.prank(alice); dao.propose("Test", "");
        vm.prank(bob); dao.vote(0, true);
        vm.prank(bob);
        vm.expectRevert(bytes("Already voted"));
        dao.vote(0, true);
    }

    function test_RevertExpired() public {
        vm.prank(alice); dao.propose("Test", "");
        vm.warp(block.timestamp + 3 days + 1);
        vm.prank(bob);
        vm.expectRevert(bytes("Voting ended"));
        dao.vote(0, true);
    }

    function test_Result() public {
        vm.prank(alice); dao.propose("Test", "");
        vm.prank(alice); dao.vote(0, true);
        vm.prank(bob); dao.vote(0, false);
        vm.warp(block.timestamp + 3 days + 1);
        assertEq(dao.getResult(0), "Tied");
    }

    function test_Stats() public {
        vm.prank(alice); dao.propose("Test", "");
        vm.prank(bob); dao.vote(0, true);
        assertEq(dao.totalBurned(), 1100 * 1e18);
        assertEq(dao.totalVotes(), 1);
    }
}
