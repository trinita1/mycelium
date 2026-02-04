// SPDX-License-Identifier: MIT
pragma solidity >=0.8.21;

import { System } from "@latticexyz/world/src/System.sol";
import { Spore, SporeData } from "../codegen/index.sol";

/// @title RenderSystem - On-Chain SVG Generator for Mycelium Spores
/// @notice Generates 100% on-chain SVG art based on spore data
contract RenderSystem is System {
    
    string constant SVG_HEADER = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400">';
    string constant SVG_FOOTER = '</svg>';
    
    // Base64 encoding table
    string constant TABLE = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    
    /// @notice Generate complete SVG for a spore
    /// @param tokenId The spore token ID
    /// @return SVG string
    function generateSVG(uint256 tokenId) public view returns (string memory) {
        SporeData memory spore = Spore.get(tokenId);
        
        uint256 complexity = _calculateComplexity(spore);
        
        string memory content;
        if (complexity < 5) {
            content = _generateSimpleCircle(spore);
        } else if (complexity <= 15) {
            content = _generateGeometricPattern(spore);
        } else {
            content = _generateComplexMycelium(spore);
        }
        
        return string(abi.encodePacked(
            SVG_HEADER,
            _generateBackground(spore),
            content,
            SVG_FOOTER
        ));
    }
    
    /// @notice Generate JSON metadata for NFT
    /// @param tokenId The spore token ID
    /// @return JSON string with base64 encoded SVG
    function generateJSON(uint256 tokenId) public view returns (string memory) {
        SporeData memory spore = Spore.get(tokenId);
        string memory svg = generateSVG(tokenId);
        
        uint256 complexity = _calculateComplexity(spore);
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
            _toString(tokenId),
            '","description":"A living cellular automaton evolving on-chain. Generation ',
            _toString(spore.generation),
            ', Fusions: ',
            _toString(spore.fusionCount),
            ', Complexity: ',
            level,
            '","image":"data:image/svg+xml;base64,',
            _base64Encode(bytes(svg)),
            '","attributes":[',
            _generateAttributes(spore, complexity),
            ']}'
        ));
    }
    
    /// @notice Calculate complexity from spore data
    function _calculateComplexity(SporeData memory spore) internal pure returns (uint256) {
        return spore.generation + (spore.fusionCount * 2);
    }
    
    /// @notice Extract color from pattern hash
    /// @param hash The pattern hash
    /// @param offset Byte offset to extract from
    /// @return Hex color string (e.g., "#FF5733")
    function _hashToColor(bytes32 hash, uint256 offset) internal pure returns (string memory) {
        bytes memory hexChars = "0123456789ABCDEF";
        bytes memory color = new bytes(7);
        color[0] = '#';
        
        for (uint256 i = 0; i < 6; i++) {
            uint8 b = uint8(hash[((offset + i / 2) % 32)]);
            if (i % 2 == 0) {
                color[i + 1] = hexChars[b >> 4];
            } else {
                color[i + 1] = hexChars[b & 0x0F];
            }
        }
        
        return string(color);
    }
    
    /// @notice Generate background gradient
    function _generateBackground(SporeData memory spore) internal pure returns (string memory) {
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
    
    /// @notice Level 1: Simple circle with pulsing glow
    function _generateSimpleCircle(SporeData memory spore) internal pure returns (string memory) {
        string memory primaryColor = _hashToColor(spore.patternHash, 4);
        string memory glowColor = _hashToColor(spore.patternHash, 10);
        
        // Size based on generation (50-100)
        uint256 radius = 50 + (spore.generation * 5);
        if (radius > 100) radius = 100;
        
        return string(abi.encodePacked(
            '<defs><filter id="glow"><feGaussianBlur stdDeviation="8" result="blur"/><feMerge><feMergeNode in="blur"/><feMergeNode in="SourceGraphic"/></feMerge></filter></defs>',
            '<circle cx="200" cy="200" r="',
            _toString(radius + 20),
            '" fill="',
            glowColor,
            '" opacity="0.3" filter="url(#glow)"/>',
            '<circle cx="200" cy="200" r="',
            _toString(radius),
            '" fill="',
            primaryColor,
            '" opacity="0.9"/>',
            '<circle cx="200" cy="200" r="',
            _toString(radius / 2),
            '" fill="#ffffff" opacity="0.2"/>'
        ));
    }
    
    /// @notice Level 2: Geometric pattern with circles and lines
    function _generateGeometricPattern(SporeData memory spore) internal pure returns (string memory) {
        string memory color1 = _hashToColor(spore.patternHash, 2);
        string memory color2 = _hashToColor(spore.patternHash, 6);
        string memory color3 = _hashToColor(spore.patternHash, 12);
        
        bytes memory result = abi.encodePacked(
            '<defs><filter id="glow2"><feGaussianBlur stdDeviation="4"/></filter></defs>',
            '<g filter="url(#glow2)">'
        );
        
        // Generate concentric rings
        uint256 numRings = 3 + (spore.generation % 4);
        for (uint256 i = 0; i < numRings; i++) {
            uint256 r = 40 + (i * 30);
            result = abi.encodePacked(
                result,
                '<circle cx="200" cy="200" r="',
                _toString(r),
                '" fill="none" stroke="',
                i % 2 == 0 ? color1 : color2,
                '" stroke-width="2" opacity="0.7"/>'
            );
        }
        
        // Generate radial lines
        uint256 numLines = 6 + (spore.fusionCount * 2);
        if (numLines > 16) numLines = 16;
        
        for (uint256 i = 0; i < numLines; i++) {
            uint256 angle = (i * 360) / numLines;
            (int256 x2, int256 y2) = _polarToCartesian(200, 200, 150, angle);
            
            result = abi.encodePacked(
                result,
                '<line x1="200" y1="200" x2="',
                _toSignedString(x2),
                '" y2="',
                _toSignedString(y2),
                '" stroke="',
                color3,
                '" stroke-width="1" opacity="0.5"/>'
            );
        }
        
        // Center orb
        result = abi.encodePacked(
            result,
            '</g><circle cx="200" cy="200" r="25" fill="',
            color1,
            '"/><circle cx="200" cy="200" r="12" fill="#ffffff" opacity="0.4"/>'
        );
        
        return string(result);
    }
    
    /// @notice Level 3: Complex mycelium network with branches
    function _generateComplexMycelium(SporeData memory spore) internal pure returns (string memory) {
        string memory color1 = _hashToColor(spore.patternHash, 0);
        string memory color2 = _hashToColor(spore.patternHash, 4);
        string memory color3 = _hashToColor(spore.patternHash, 8);
        string memory color4 = _hashToColor(spore.patternHash, 16);
        
        bytes memory result = abi.encodePacked(
            '<defs>',
            '<filter id="glow3"><feGaussianBlur stdDeviation="3"/></filter>',
            '<linearGradient id="branch" x1="0%" y1="0%" x2="100%" y2="0%">',
            '<stop offset="0%" stop-color="', color1, '"/>',
            '<stop offset="100%" stop-color="', color2, '"/>',
            '</linearGradient>',
            '</defs>',
            '<g filter="url(#glow3)">'
        );
        
        // Generate main branches from center
        uint256 numBranches = 5 + (spore.generation % 4);
        uint256 seed = uint256(spore.patternHash);
        
        for (uint256 i = 0; i < numBranches; i++) {
            uint256 angle = (i * 360) / numBranches + (seed % 30);
            uint256 length = 80 + ((seed >> (i * 8)) % 70);
            
            (int256 x1, int256 y1) = _polarToCartesian(200, 200, 20, angle);
            (int256 x2, int256 y2) = _polarToCartesian(200, 200, length, angle);
            
            // Main branch
            result = abi.encodePacked(
                result,
                '<path d="M200,200 Q',
                _toSignedString(x1 + int256((seed >> i) % 40) - 20), ',',
                _toSignedString(y1 + int256((seed >> (i+4)) % 40) - 20), ' ',
                _toSignedString(x2), ',',
                _toSignedString(y2),
                '" fill="none" stroke="url(#branch)" stroke-width="3" stroke-linecap="round"/>'
            );
            
            // Sub-branches
            if (spore.fusionCount > 0) {
                uint256 numSub = 2 + (spore.fusionCount % 3);
                for (uint256 j = 0; j < numSub; j++) {
                    uint256 subAngle = angle + 30 + (j * 20);
                    uint256 startDist = 30 + (j * 20);
                    uint256 subLength = 30 + ((seed >> (j * 4)) % 40);
                    
                    (int256 sx1, int256 sy1) = _polarToCartesian(200, 200, startDist, angle);
                    (int256 sx2, int256 sy2) = _polarToCartesian(int256(uint256(200) + uint256(sx1 > 200 ? sx1 - 200 : 200 - sx1) / 2), 
                                                                  int256(uint256(200) + uint256(sy1 > 200 ? sy1 - 200 : 200 - sy1) / 2), 
                                                                  subLength, subAngle);
                    
                    result = abi.encodePacked(
                        result,
                        '<line x1="', _toSignedString(sx1),
                        '" y1="', _toSignedString(sy1),
                        '" x2="', _toSignedString(sx2),
                        '" y2="', _toSignedString(sy2),
                        '" stroke="', color3,
                        '" stroke-width="1.5" opacity="0.6"/>'
                    );
                }
            }
            
            // Node at end of branch
            result = abi.encodePacked(
                result,
                '<circle cx="', _toSignedString(x2),
                '" cy="', _toSignedString(y2),
                '" r="', _toString(4 + (i % 3)),
                '" fill="', color4, '"/>'
            );
        }
        
        // Center nucleus
        result = abi.encodePacked(
            result,
            '</g>',
            '<circle cx="200" cy="200" r="20" fill="', color1, '"/>',
            '<circle cx="200" cy="200" r="12" fill="', color2, '" opacity="0.8"/>',
            '<circle cx="200" cy="200" r="5" fill="#ffffff" opacity="0.6"/>'
        );
        
        return string(result);
    }
    
    /// @notice Generate NFT attributes JSON
    function _generateAttributes(SporeData memory spore, uint256 complexity) internal pure returns (string memory) {
        string memory aliveStatus = spore.isAlive ? "true" : "false";
        
        return string(abi.encodePacked(
            '{"trait_type":"Generation","value":', _toString(spore.generation), '},',
            '{"trait_type":"Fusion Count","value":', _toString(spore.fusionCount), '},',
            '{"trait_type":"Complexity","value":', _toString(complexity), '},',
            '{"trait_type":"Position X","value":', _toString(spore.x), '},',
            '{"trait_type":"Position Y","value":', _toString(spore.y), '},',
            '{"trait_type":"Alive","value":"', aliveStatus, '"}'
        ));
    }
    
    /// @notice Convert polar coordinates to cartesian
    function _polarToCartesian(
        int256 cx, 
        int256 cy, 
        uint256 radius, 
        uint256 angleDegrees
    ) internal pure returns (int256 x, int256 y) {
        // Approximate sin/cos using lookup (every 30 degrees)
        // sin values * 1000 for precision
        int256[12] memory sinTable = [int256(0), 500, 866, 1000, 866, 500, 0, -500, -866, -1000, -866, -500];
        int256[12] memory cosTable = [int256(1000), 866, 500, 0, -500, -866, -1000, -866, -500, 0, 500, 866];
        
        uint256 index = (angleDegrees / 30) % 12;
        
        x = cx + (int256(radius) * cosTable[index]) / 1000;
        y = cy + (int256(radius) * sinTable[index]) / 1000;
    }
    
    /// @notice Convert uint to string
    function _toString(uint256 value) internal pure returns (string memory) {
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
    
    /// @notice Convert int to string (handles negatives)
    function _toSignedString(int256 value) internal pure returns (string memory) {
        if (value >= 0) {
            return _toString(uint256(value));
        }
        return string(abi.encodePacked("-", _toString(uint256(-value))));
    }
    
    /// @notice Base64 encode bytes
    function _base64Encode(bytes memory data) internal pure returns (string memory) {
        if (data.length == 0) return "";
        
        bytes memory table = bytes(TABLE);
        uint256 encodedLen = 4 * ((data.length + 2) / 3);
        bytes memory result = new bytes(encodedLen);
        
        uint256 i = 0;
        uint256 j = 0;
        
        while (i < data.length) {
            uint256 a = uint256(uint8(data[i++]));
            uint256 b = i < data.length ? uint256(uint8(data[i++])) : 0;
            uint256 c = i < data.length ? uint256(uint8(data[i++])) : 0;
            
            uint256 triple = (a << 16) | (b << 8) | c;
            
            result[j++] = table[(triple >> 18) & 0x3F];
            result[j++] = table[(triple >> 12) & 0x3F];
            result[j++] = table[(triple >> 6) & 0x3F];
            result[j++] = table[triple & 0x3F];
        }
        
        // Padding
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
