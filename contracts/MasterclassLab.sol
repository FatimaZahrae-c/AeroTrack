// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";

contract MasterclassLab is ERC721URIStorage, Ownable {
    uint256 private _tokenIdCounter;

    struct Masterclass {
        string title;
        string description;
        address instructor;
        uint256 price;
        uint256 maxStudents;
        uint256 enrolledStudents;
        uint256 startDate;
        bool active;
    }

    struct Certificate {
        uint256 masterclassId;
        address student;
        uint256 issuedDate;
        bool completed;
    }

    mapping(uint256 => Masterclass) public masterclasses;
    mapping(uint256 => Certificate) public certificates;
    mapping(address => uint256[]) public studentEnrollments;
    mapping(uint256 => mapping(address => bool)) public isEnrolled;
    mapping(address => uint256) public instructorBalance;

    uint256 private masterclassCounter;
    uint256 public platformFeePercentage = 10;

    event MasterclassCreated(
        uint256 indexed masterclassId,
        string title,
        address indexed instructor,
        uint256 price
    );

    event StudentEnrolled(
        uint256 indexed masterclassId,
        address indexed student,
        uint256 timestamp
    );

    event CertificateIssued(
        uint256 indexed tokenId,
        uint256 indexed masterclassId,
        address indexed student
    );

    event MasterclassDeactivated(uint256 indexed masterclassId);

    modifier masterclassExists(uint256 _masterclassId) {
        require(
            _masterclassId < masterclassCounter,
            "Masterclass does not exist"
        );
        _;
    }

    modifier onlyInstructor(uint256 _masterclassId) {
        require(
            masterclasses[_masterclassId].instructor == msg.sender,
            "Only instructor can perform this action"
        );
        _;
    }

    constructor(address initialOwner) ERC721("MasterclassLab Certificate", "MLC") Ownable(initialOwner) {}

    function createMasterclass(
        string memory _title,
        string memory _description,
        uint256 _price,
        uint256 _maxStudents,
        uint256 _startDate
    ) external returns (uint256) {
        require(bytes(_title).length > 0, "Title cannot be empty");
        require(_maxStudents > 0, "Max students must be greater than 0");
        require(_startDate > block.timestamp, "Start date must be in future");

        uint256 masterclassId = masterclassCounter;
        masterclassCounter++;

        masterclasses[masterclassId] = Masterclass({
            title: _title,
            description: _description,
            instructor: msg.sender,
            price: _price,
            maxStudents: _maxStudents,
            enrolledStudents: 0,
            startDate: _startDate,
            active: true
        });

        emit MasterclassCreated(masterclassId, _title, msg.sender, _price);
        return masterclassId;
    }

    function enrollStudent(uint256 _masterclassId)
        external
        payable
        masterclassExists(_masterclassId)
    {
        Masterclass storage masterclass = masterclasses[_masterclassId];
        require(masterclass.active, "Masterclass is not active");
        require(
            !isEnrolled[_masterclassId][msg.sender],
            "Already enrolled in this masterclass"
        );
        require(
            masterclass.enrolledStudents < masterclass.maxStudents,
            "Masterclass is full"
        );
        require(msg.value == masterclass.price, "Incorrect payment amount");

        isEnrolled[_masterclassId][msg.sender] = true;
        masterclass.enrolledStudents++;
        studentEnrollments[msg.sender].push(_masterclassId);

        uint256 platformFee = (msg.value * platformFeePercentage) / 100;
        uint256 instructorPayment = msg.value - platformFee;
        instructorBalance[masterclass.instructor] += instructorPayment;

        emit StudentEnrolled(_masterclassId, msg.sender, block.timestamp);
    }

    function issueCertificate(
        uint256 _masterclassId,
        address _student,
        string memory _tokenURI
    ) external masterclassExists(_masterclassId) onlyInstructor(_masterclassId) {
        require(
            isEnrolled[_masterclassId][_student],
            "Student is not enrolled in this masterclass"
        );

        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;

        certificates[tokenId] = Certificate({
            masterclassId: _masterclassId,
            student: _student,
            issuedDate: block.timestamp,
            completed: true
        });

        _safeMint(_student, tokenId);
        _setTokenURI(tokenId, _tokenURI);
        emit CertificateIssued(tokenId, _masterclassId, _student);
    }

    function deactivateMasterclass(uint256 _masterclassId)
        external
        masterclassExists(_masterclassId)
        onlyInstructor(_masterclassId)
    {
        masterclasses[_masterclassId].active = false;
        emit MasterclassDeactivated(_masterclassId);
    }

    function withdrawInstructorBalance() external {
        uint256 balance = instructorBalance[msg.sender];
        require(balance > 0, "No balance to withdraw");

        instructorBalance[msg.sender] = 0;
        (bool success, ) = msg.sender.call{value: balance}("");
        require(success, "Withdrawal failed");
    }

    function getMasterclassDetails(uint256 _masterclassId)
        external
        view
        masterclassExists(_masterclassId)
        returns (Masterclass memory)
    {
        return masterclasses[_masterclassId];
    }

    function getStudentEnrollments(address _student)
        external
        view
        returns (uint256[] memory)
    {
        return studentEnrollments[_student];
    }

    function getCertificateDetails(uint256 _tokenId)
        external
        view
        returns (Certificate memory)
    {
        require(_exists(_tokenId), "Certificate does not exist");
        return certificates[_tokenId];
    }

    function _exists(uint256 tokenId) internal view returns (bool) {
        try this.ownerOf(tokenId) returns (address) {
            return true;
        } catch {
            return false;
        }
    }
}
