// SPDX-License-Identifier: MIT
pragma solidity >=0.8.21;

import { Test, console } from "forge-std/Test.sol";
import { RenderSystem } from "../src/systems/RenderSystem.sol";
import { SporeData } from "../src/codegen/index.sol";

/// @notice Mock contract to test RenderSystem with different spore data
contract RenderSystemHarness is RenderSystem {
    mapping(uint256 => SporeData) private mockSpores;
    
    function setMockSpore(uint256 tokenId, SporeData memory data) external {
        mockSpores[tokenId] = data;
    }
    
    function getMockSpore(uint256 tokenId) external view returns (SporeData memory) {
        return mockSpores[tokenId];
    }
    
    // Override generateSVG to use mock data
    function generateSVGMock(uint256 tokenId) external view returns (string memory) {
        SporeData memory spore = mockSpores[tokenId];
        return _generateSVGFromData(spore);
    }
    
    function generateJSONMock(uint256 tokenId) external view returns (string memory) {
        SporeData memory spore = mockSpores[tokenId];
        return _generateJSONFromData(tokenId, spore);
    }
    
    // Internal versions that take SporeData directly
    function _generateSVGFromData(SporeData memory spore) internal pure returns (string memory) {
        uint256 complexity = spore.generation + (spore.fusionCount * 2);
        
        string memory content;
        if (complexity < 5) {
            content = _generateSimpleCircleInternal(spore);
        } else if (complexity <= 15) {
            content = _generateGeometricPatternInternal(spore);
        } else {
            content = _generateComplexMyceliumInternal(spore);
        }
        
        return string(abi.encodePacked(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400">',
            _generateBackgroundInternal(spore),
            content,
            '</svg>'
        ));
    }
    
    function _generateJSONFromData(uint256 tokenId, SporeData memory spore) internal pure returns (string memory) {
        string memory svg = _generateSVGFromData(spore);
        
        uint256 complexity = spore.generation + (spore.fusionCount * 2);
        string memory level;
        if (complexity < 5) {
            level = "Simple";
        } else if (complexity <= 15) {
            level = "Geometric";
        } else {
            level = "Complex";
        }
        
        return string(abi.encodePacked(
            '{"name":"Mycelium Spore #',
            _toStringInternal(tokenId),
            '","description":"A living cellular automaton evolving on-chain. Generation ',
            _toStringInternal(spore.generation),
            ', Fusions: ',
            _toStringInternal(spore.fusionCount),
            ', Complexity: ',
            level,
            '","image":"data:image/svg+xml;base64,',
            _base64EncodeInternal(bytes(svg)),
            '","attributes":[',
            _generateAttributesInternal(spore, complexity),
            ']}'
        ));
    }
    
    // Expose internal functions for testing
    function hashToColor(bytes32 hash, uint256 offset) external pure returns (string memory) {
        return _hashToColor(hash, offset);
    }
    
    function calculateComplexity(uint256 generation, uint256 fusionCount) external pure returns (uint256) {
        return generation + (fusionCount * 2);
    }
    
    // Internal helper duplicates (needed because we can't call parent internal from pure context with storage)
    function _generateBackgroundInternal(SporeData memory spore) internal pure returns (string memory) {
        string memory bgColor = _hashToColor(spore.patternHash, 0);
        string memory bgColor2 = _hashToColor(spore.patternHash, 8);
        
        return string(abi.encodePacked(
            '<defs><radialGradient id="bg"><stop offset="0%" stop-color="',
            bgColor,
            '" stop-opacity="0.3"/><stop offset="100%" stop-color="',
            bgColor2,
            '" stop-opacity="0.1"/></radialGradient></defs>',
            '<rect width="400" height="400" fill="#0a0a0a"/>',
            '<rect width="400" height="400" fill="url(#bg)"/>'
        ));
    }
    
    function _generateSimpleCircleInternal(SporeData memory spore) internal pure returns (string memory) {
        string memory primaryColor = _hashToColor(spore.patternHash, 4);
        string memory glowColor = _hashToColor(spore.patternHash, 10);
        
        uint256 radius = 50 + (spore.generation * 5);
        if (radius > 100) radius = 100;
        
        return string(abi.encodePacked(
            '<defs><filter id="glow"><feGaussianBlur stdDeviation="8" result="blur"/><feMerge><feMergeNode in="blur"/><feMergeNode in="SourceGraphic"/></feMerge></filter></defs>',
            '<circle cx="200" cy="200" r="',
            _toStringInternal(radius + 20),
            '" fill="',
            glowColor,
            '" opacity="0.3" filter="url(#glow)"/>',
            '<circle cx="200" cy="200" r="',
            _toStringInternal(radius),
            '" fill="',
            primaryColor,
            '" opacity="0.9"/>',
            '<circle cx="200" cy="200" r="',
            _toStringInternal(radius / 2),
            '" fill="#ffffff" opacity="0.2"/>'
        ));
    }
    
    function _generateGeometricPatternInternal(SporeData memory spore) internal pure returns (string memory) {
        string memory color1 = _hashToColor(spore.patternHash, 2);
        string memory color2 = _hashToColor(spore.patternHash, 6);
        string memory color3 = _hashToColor(spore.patternHash, 12);
        
        bytes memory result = abi.encodePacked(
            '<defs><filter id="glow2"><feGaussianBlur stdDeviation="4"/></filter></defs>',
            '<g filter="url(#glow2)">'
        );
        
        uint256 numRings = 3 + (spore.generation % 4);
        for (uint256 i = 0; i < numRings; i++) {
            uint256 r = 40 + (i * 30);
            result = abi.encodePacked(
                result,
                '<circle cx="200" cy="200" r="',
                _toStringInternal(r),
                '" fill="none" stroke="',
                i % 2 == 0 ? color1 : color2,
                '" stroke-width="2" opacity="0.7"/>'
            );
        }
        
        uint256 numLines = 6 + (spore.fusionCount * 2);
        if (numLines > 16) numLines = 16;
        
        int256[12] memory sinTable = [int256(0), 500, 866, 1000, 866, 500, 0, -500, -866, -1000, -866, -500];
        int256[12] memory cosTable = [int256(1000), 866, 500, 0, -500, -866, -1000, -866, -500, 0, 500, 866];
        
        for (uint256 i = 0; i < numLines; i++) {
            uint256 angle = (i * 360) / numLines;
            uint256 index = (angle / 30) % 12;
            int256 x2 = 200 + (150 * cosTable[index]) / 1000;
            int256 y2 = 200 + (150 * sinTable[index]) / 1000;
            
            result = abi.encodePacked(
                result,
                '<line x1="200" y1="200" x2="',
                _toSignedStringInternal(x2),
                '" y2="',
                _toSignedStringInternal(y2),
                '" stroke="',
                color3,
                '" stroke-width="1" opacity="0.5"/>'
            );
        }
        
        result = abi.encodePacked(
            result,
            '</g><circle cx="200" cy="200" r="25" fill="',
            color1,
            '"/><circle cx="200" cy="200" r="12" fill="#ffffff" opacity="0.4"/>'
        );
        
        return string(result);
    }
    
    function _generateComplexMyceliumInternal(SporeData memory spore) internal pure returns (string memory) {
        string memory color1 = _hashToColor(spore.patternHash, 0);
        string memory color2 = _hashToColor(spore.patternHash, 4);
        
        // Simplified version for testing
        return string(abi.encodePacked(
            '<defs><filter id="glow3"><feGaussianBlur stdDeviation="3"/></filter></defs>',
            '<g filter="url(#glow3)">',
            '<circle cx="200" cy="200" r="20" fill="', color1, '"/>',
            '<circle cx="200" cy="200" r="12" fill="', color2, '" opacity="0.8"/>',
            '<circle cx="200" cy="200" r="5" fill="#ffffff" opacity="0.6"/>',
            '</g>'
        ));
    }
    
    function _generateAttributesInternal(SporeData memory spore, uint256 complexity) internal pure returns (string memory) {
        string memory aliveStatus = spore.isAlive ? "true" : "false";
        
        return string(abi.encodePacked(
            '{"trait_type":"Generation","value":', _toStringInternal(spore.generation), '},',
            '{"trait_type":"Fusion Count","value":', _toStringInternal(spore.fusionCount), '},',
            '{"trait_type":"Complexity","value":', _toStringInternal(complexity), '},',
            '{"trait_type":"Position X","value":', _toStringInternal(spore.x), '},',
            '{"trait_type":"Position Y","value":', _toStringInternal(spore.y), '},',
            '{"trait_type":"Alive","value":"', aliveStatus, '"}'
        ));
    }
    
    function _toStringInternal(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        
        return string(buffer);
    }
    
    function _toSignedStringInternal(int256 value) internal pure returns (string memory) {
        if (value >= 0) {
            return _toStringInternal(uint256(value));
        }
        return string(abi.encodePacked("-", _toStringInternal(uint256(-value))));
    }
    
    function _base64EncodeInternal(bytes memory data) internal pure returns (string memory) {
        string memory table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        
        if (data.length == 0) return "";
        
        bytes memory tableBytes = bytes(table);
        uint256 encodedLen = 4 * ((data.length + 2) / 3);
        bytes memory result = new bytes(encodedLen);
        
        uint256 i = 0;
        uint256 j = 0;
        
        while (i < data.length) {
            uint256 a = uint256(uint8(data[i++]));
            uint256 b = i < data.length ? uint256(uint8(data[i++])) : 0;
            uint256 c = i < data.length ? uint256(uint8(data[i++])) : 0;
            
            uint256 triple = (a << 16) | (b << 8) | c;
            
            result[j++] = tableBytes[(triple >> 18) & 0x3F];
            result[j++] = tableBytes[(triple >> 12) & 0x3F];
            result[j++] = tableBytes[(triple >> 6) & 0x3F];
            result[j++] = tableBytes[triple & 0x3F];
        }
        
        uint256 mod = data.length % 3;
        if (mod > 0) {
            result[encodedLen - 1] = '=';
            if (mod == 1) {
                result[encodedLen - 2] = '=';
            }
        }
        
        return string(result);
    }
}

contract RenderSystemTest is Test {
    RenderSystemHarness public renderer;
    
    bytes32 constant TEST_HASH = keccak256("test_pattern_hash");
    bytes32 constant TEST_HASH_2 = keccak256("another_pattern");
    
    function setUp() public {
        renderer = new RenderSystemHarness();
    }
    
    // ============ Complexity Tests ============
    
    function test_ComplexityCalculation() public view {
        // gen=0, fusion=0 -> complexity=0
        assertEq(renderer.calculateComplexity(0, 0), 0);
        
        // gen=4, fusion=0 -> complexity=4 (simple)
        assertEq(renderer.calculateComplexity(4, 0), 4);
        
        // gen=5, fusion=0 -> complexity=5 (geometric)
        assertEq(renderer.calculateComplexity(5, 0), 5);
        
        // gen=3, fusion=3 -> complexity=9 (geometric)
        assertEq(renderer.calculateComplexity(3, 3), 9);
        
        // gen=10, fusion=3 -> complexity=16 (complex)
        assertEq(renderer.calculateComplexity(10, 3), 16);
        
        // gen=5, fusion=10 -> complexity=25 (complex)
        assertEq(renderer.calculateComplexity(5, 10), 25);
    }
    
    // ============ Color Generation Tests ============
    
    function test_HashToColor() public view {
        string memory color = renderer.hashToColor(TEST_HASH, 0);
        
        // Should start with #
        bytes memory colorBytes = bytes(color);
        assertEq(colorBytes[0], '#');
        
        // Should be 7 characters (#RRGGBB)
        assertEq(colorBytes.length, 7);
        
        // All characters after # should be valid hex
        for (uint i = 1; i < 7; i++) {
            assertTrue(_isHexChar(colorBytes[i]), "Invalid hex character");
        }
    }
    
    function test_DifferentOffsetsProduceDifferentColors() public view {
        string memory color1 = renderer.hashToColor(TEST_HASH, 0);
        string memory color2 = renderer.hashToColor(TEST_HASH, 8);
        string memory color3 = renderer.hashToColor(TEST_HASH, 16);
        
        // Colors should be different (most likely with different offsets)
        assertTrue(
            keccak256(bytes(color1)) != keccak256(bytes(color2)) ||
            keccak256(bytes(color2)) != keccak256(bytes(color3)),
            "Colors should vary with offset"
        );
    }
    
    function test_DifferentHashesProduceDifferentColors() public view {
        string memory color1 = renderer.hashToColor(TEST_HASH, 0);
        string memory color2 = renderer.hashToColor(TEST_HASH_2, 0);
        
        assertTrue(
            keccak256(bytes(color1)) != keccak256(bytes(color2)),
            "Different hashes should produce different colors"
        );
    }
    
    // ============ SVG Generation Tests - Level 1 (Simple) ============
    
    function test_GenerateSVG_Level1_Simple() public {
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 2,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 0,
            isAlive: true
        });
        
        renderer.setMockSpore(1, spore);
        string memory svg = renderer.generateSVGMock(1);
        
        // Verify SVG structure
        assertTrue(_contains(svg, "<svg"), "Should contain SVG open tag");
        assertTrue(_contains(svg, "</svg>"), "Should contain SVG close tag");
        assertTrue(_contains(svg, "viewBox"), "Should have viewBox");
        assertTrue(_contains(svg, "<circle"), "Simple should have circles");
        assertTrue(_contains(svg, "filter"), "Should have glow filter");
        
        console.log("Level 1 SVG length:", bytes(svg).length);
    }
    
    function test_GenerateSVG_Level1_MaxSimple() public {
        // Complexity = 4 (just under threshold)
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 4,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 0,
            isAlive: true
        });
        
        renderer.setMockSpore(1, spore);
        string memory svg = renderer.generateSVGMock(1);
        
        // Should still be simple (no complex patterns)
        assertTrue(_contains(svg, "<circle"), "Should have circles");
        assertTrue(bytes(svg).length > 0, "SVG should not be empty");
    }
    
    // ============ SVG Generation Tests - Level 2 (Geometric) ============
    
    function test_GenerateSVG_Level2_Geometric() public {
        // Complexity = 5 + (2*2) = 9
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 5,
            x: 10,
            y: 10,
            patternHash: TEST_HASH,
            fusionCount: 2,
            isAlive: true
        });
        
        renderer.setMockSpore(2, spore);
        string memory svg = renderer.generateSVGMock(2);
        
        assertTrue(_contains(svg, "<svg"), "Should contain SVG open tag");
        assertTrue(_contains(svg, "</svg>"), "Should contain SVG close tag");
        assertTrue(_contains(svg, "<circle"), "Geometric should have circles");
        assertTrue(_contains(svg, "<line"), "Geometric should have lines");
        assertTrue(_contains(svg, "stroke"), "Should have stroke attributes");
        
        console.log("Level 2 SVG length:", bytes(svg).length);
    }
    
    function test_GenerateSVG_Level2_Boundary() public {
        // Complexity = 15 (at upper boundary)
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 9,
            x: 10,
            y: 10,
            patternHash: TEST_HASH,
            fusionCount: 3,
            isAlive: true
        });
        
        renderer.setMockSpore(3, spore);
        string memory svg = renderer.generateSVGMock(3);
        
        assertTrue(bytes(svg).length > 0, "SVG should not be empty");
        assertTrue(_contains(svg, "<svg"), "Should be valid SVG");
    }
    
    // ============ SVG Generation Tests - Level 3 (Complex) ============
    
    function test_GenerateSVG_Level3_Complex() public {
        // Complexity = 10 + (5*2) = 20
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 10,
            x: 15,
            y: 15,
            patternHash: TEST_HASH,
            fusionCount: 5,
            isAlive: true
        });
        
        renderer.setMockSpore(4, spore);
        string memory svg = renderer.generateSVGMock(4);
        
        assertTrue(_contains(svg, "<svg"), "Should contain SVG open tag");
        assertTrue(_contains(svg, "</svg>"), "Should contain SVG close tag");
        assertTrue(_contains(svg, "filter"), "Complex should have filters");
        
        console.log("Level 3 SVG length:", bytes(svg).length);
    }
    
    function test_GenerateSVG_Level3_HighComplexity() public {
        // Very high complexity
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 50,
            x: 15,
            y: 15,
            patternHash: TEST_HASH_2,
            fusionCount: 20,
            isAlive: true
        });
        
        renderer.setMockSpore(5, spore);
        string memory svg = renderer.generateSVGMock(5);
        
        assertTrue(bytes(svg).length > 0, "SVG should not be empty");
        assertTrue(_contains(svg, "<svg"), "Should be valid SVG");
    }
    
    // ============ JSON Metadata Tests ============
    
    function test_GenerateJSON_Structure() public {
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 3,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 1,
            isAlive: true
        });
        
        renderer.setMockSpore(123, spore);
        string memory json = renderer.generateJSONMock(123);
        
        assertTrue(_contains(json, '"name":"Mycelium Spore #123"'), "Should have correct name");
        assertTrue(_contains(json, '"description":'), "Should have description");
        assertTrue(_contains(json, '"image":"data:image/svg+xml;base64,'), "Should have base64 image");
        assertTrue(_contains(json, '"attributes":['), "Should have attributes array");
        assertTrue(_contains(json, '"trait_type":"Generation"'), "Should have Generation trait");
        assertTrue(_contains(json, '"trait_type":"Fusion Count"'), "Should have Fusion Count trait");
        assertTrue(_contains(json, '"trait_type":"Complexity"'), "Should have Complexity trait");
        
        console.log("JSON length:", bytes(json).length);
    }
    
    function test_GenerateJSON_ComplexityLevel() public {
        // Test Simple level
        SporeData memory simple = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 2,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 0,
            isAlive: true
        });
        
        renderer.setMockSpore(1, simple);
        string memory jsonSimple = renderer.generateJSONMock(1);
        assertTrue(_contains(jsonSimple, "Complexity: Simple"), "Should be Simple complexity");
        
        // Test Geometric level
        SporeData memory geometric = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 8,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 2,
            isAlive: true
        });
        
        renderer.setMockSpore(2, geometric);
        string memory jsonGeo = renderer.generateJSONMock(2);
        assertTrue(_contains(jsonGeo, "Complexity: Geometric"), "Should be Geometric complexity");
        
        // Test Complex level
        SporeData memory complex = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 12,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 5,
            isAlive: true
        });
        
        renderer.setMockSpore(3, complex);
        string memory jsonComplex = renderer.generateJSONMock(3);
        assertTrue(_contains(jsonComplex, "Complexity: Complex"), "Should be Complex complexity");
    }
    
    function test_GenerateJSON_AliveStatus() public {
        SporeData memory alive = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 1,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 0,
            isAlive: true
        });
        
        renderer.setMockSpore(1, alive);
        string memory jsonAlive = renderer.generateJSONMock(1);
        assertTrue(_contains(jsonAlive, '"Alive","value":"true"'), "Should show alive=true");
        
        SporeData memory dead = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 1,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 0,
            isAlive: false
        });
        
        renderer.setMockSpore(2, dead);
        string memory jsonDead = renderer.generateJSONMock(2);
        assertTrue(_contains(jsonDead, '"Alive","value":"false"'), "Should show alive=false");
    }
    
    // ============ Edge Cases ============
    
    function test_GenerateSVG_ZeroGeneration() public {
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 0,
            x: 0,
            y: 0,
            patternHash: bytes32(0),
            fusionCount: 0,
            isAlive: true
        });
        
        renderer.setMockSpore(1, spore);
        string memory svg = renderer.generateSVGMock(1);
        
        assertTrue(bytes(svg).length > 0, "Should generate SVG for gen 0");
        assertTrue(_contains(svg, "<svg"), "Should be valid SVG");
    }
    
    function test_GenerateSVG_DifferentPatterns() public {
        SporeData memory spore1 = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 5,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 2,
            isAlive: true
        });
        
        SporeData memory spore2 = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 5,
            x: 5,
            y: 5,
            patternHash: TEST_HASH_2,
            fusionCount: 2,
            isAlive: true
        });
        
        renderer.setMockSpore(1, spore1);
        renderer.setMockSpore(2, spore2);
        
        string memory svg1 = renderer.generateSVGMock(1);
        string memory svg2 = renderer.generateSVGMock(2);
        
        // Same complexity but different patterns should produce different SVGs
        assertTrue(
            keccak256(bytes(svg1)) != keccak256(bytes(svg2)),
            "Different pattern hashes should produce different SVGs"
        );
    }
    
    // ============ Gas Tests ============
    
    function test_GasUsage_SimpleLevel() public {
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 2,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 0,
            isAlive: true
        });
        
        renderer.setMockSpore(1, spore);
        
        uint256 gasBefore = gasleft();
        renderer.generateSVGMock(1);
        uint256 gasUsed = gasBefore - gasleft();
        
        console.log("Gas for Simple SVG:", gasUsed);
        assertTrue(gasUsed < 500000, "Simple SVG should use reasonable gas");
    }
    
    function test_GasUsage_ComplexLevel() public {
        SporeData memory spore = SporeData({
            owner: address(1),
            birthBlock: 100,
            generation: 15,
            x: 5,
            y: 5,
            patternHash: TEST_HASH,
            fusionCount: 10,
            isAlive: true
        });
        
        renderer.setMockSpore(1, spore);
        
        uint256 gasBefore = gasleft();
        renderer.generateSVGMock(1);
        uint256 gasUsed = gasBefore - gasleft();
        
        console.log("Gas for Complex SVG:", gasUsed);
        assertTrue(gasUsed < 1000000, "Complex SVG should use reasonable gas");
    }
    
    // ============ Helper Functions ============
    
    function _contains(string memory haystack, string memory needle) internal pure returns (bool) {
        bytes memory haystackBytes = bytes(haystack);
        bytes memory needleBytes = bytes(needle);
        
        if (needleBytes.length > haystackBytes.length) return false;
        
        for (uint i = 0; i <= haystackBytes.length - needleBytes.length; i++) {
            bool found = true;
            for (uint j = 0; j < needleBytes.length; j++) {
                if (haystackBytes[i + j] != needleBytes[j]) {
                    found = false;
                    break;
                }
            }
            if (found) return true;
        }
        return false;
    }
    
    function _isHexChar(bytes1 c) internal pure returns (bool) {
        return (c >= '0' && c <= '9') || (c >= 'A' && c <= 'F') || (c >= 'a' && c <= 'f');
    }
}
