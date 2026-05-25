import { expect } from "chai";
import { ethers } from "hardhat";
import { MasterclassLab } from "../typechain-types";

describe("MasterclassLab", function () {
  let masterclassLab: MasterclassLab;
  let owner: any;
  let instructor: any;
  let student1: any;
  let student2: any;

  beforeEach(async function () {
    [owner, instructor, student1, student2] = await ethers.getSigners();

    const MasterclassLab = await ethers.getContractFactory("MasterclassLab");
    masterclassLab = await MasterclassLab.deploy(owner.address);
    await masterclassLab.waitForDeployment();
  });

  describe("Masterclass Creation", function () {
    it("Should create a masterclass", async function () {
      const title = "Solidity Basics";
      const description = "Learn Solidity fundamentals";
      const price = ethers.parseEther("1");
      const maxStudents = 50;
      const startDate = Math.floor(Date.now() / 1000) + 86400;

      const tx = await masterclassLab
        .connect(instructor)
        .createMasterclass(title, description, price, maxStudents, startDate);

      await expect(tx)
        .to.emit(masterclassLab, "MasterclassCreated")
        .withArgs(0, title, instructor.address, price);
    });

    it("Should fail if title is empty", async function () {
      const price = ethers.parseEther("1");
      const maxStudents = 50;
      const startDate = Math.floor(Date.now() / 1000) + 86400;

      await expect(
        masterclassLab
          .connect(instructor)
          .createMasterclass("", "Description", price, maxStudents, startDate)
      ).to.be.revertedWith("Title cannot be empty");
    });

    it("Should fail if max students is 0", async function () {
      const title = "Solidity Basics";
      const price = ethers.parseEther("1");
      const startDate = Math.floor(Date.now() / 1000) + 86400;

      await expect(
        masterclassLab
          .connect(instructor)
          .createMasterclass(title, "Description", price, 0, startDate)
      ).to.be.revertedWith("Max students must be greater than 0");
    });

    it("Should fail if start date is in the past", async function () {
      const title = "Solidity Basics";
      const price = ethers.parseEther("1");
      const maxStudents = 50;
      const startDate = Math.floor(Date.now() / 1000) - 1000;

      await expect(
        masterclassLab
          .connect(instructor)
          .createMasterclass(title, "Description", price, maxStudents, startDate)
      ).to.be.revertedWith("Start date must be in future");
    });
  });

  describe("Student Enrollment", function () {
    beforeEach(async function () {
      const title = "Solidity Basics";
      const description = "Learn Solidity fundamentals";
      const price = ethers.parseEther("1");
      const maxStudents = 2;
      const startDate = Math.floor(Date.now() / 1000) + 86400;

      await masterclassLab
        .connect(instructor)
        .createMasterclass(title, description, price, maxStudents, startDate);
    });

    it("Should enroll a student", async function () {
      const price = ethers.parseEther("1");

      const tx = await masterclassLab
        .connect(student1)
        .enrollStudent(0, { value: price });

      await expect(tx)
        .to.emit(masterclassLab, "StudentEnrolled")
        .withArgs(0, student1.address, expect.any(ethers.BigNumberish));
    });

    it("Should fail if incorrect payment amount", async function () {
      const incorrectPrice = ethers.parseEther("0.5");

      await expect(
        masterclassLab
          .connect(student1)
          .enrollStudent(0, { value: incorrectPrice })
      ).to.be.revertedWith("Incorrect payment amount");
    });

    it("Should fail if student already enrolled", async function () {
      const price = ethers.parseEther("1");

      await masterclassLab
        .connect(student1)
        .enrollStudent(0, { value: price });

      await expect(
        masterclassLab
          .connect(student1)
          .enrollStudent(0, { value: price })
      ).to.be.revertedWith("Already enrolled in this masterclass");
    });

    it("Should fail if masterclass is full", async function () {
      const price = ethers.parseEther("1");

      await masterclassLab
        .connect(student1)
        .enrollStudent(0, { value: price });
      await masterclassLab
        .connect(student2)
        .enrollStudent(0, { value: price });

      const student3 = (await ethers.getSigners())[4];
      await expect(
        masterclassLab
          .connect(student3)
          .enrollStudent(0, { value: price })
      ).to.be.revertedWith("Masterclass is full");
    });
  });

  describe("Certificate Issuance", function () {
    beforeEach(async function () {
      const title = "Solidity Basics";
      const description = "Learn Solidity fundamentals";
      const price = ethers.parseEther("1");
      const maxStudents = 50;
      const startDate = Math.floor(Date.now() / 1000) + 86400;

      await masterclassLab
        .connect(instructor)
        .createMasterclass(title, description, price, maxStudents, startDate);

      await masterclassLab
        .connect(student1)
        .enrollStudent(0, { value: price });
    });

    it("Should issue a certificate", async function () {
      const tokenURI = "ipfs://QmExample";

      const tx = await masterclassLab
        .connect(instructor)
        .issueCertificate(0, student1.address, tokenURI);

      await expect(tx)
        .to.emit(masterclassLab, "CertificateIssued")
        .withArgs(0, 0, student1.address);
    });

    it("Should fail if student not enrolled", async function () {
      const tokenURI = "ipfs://QmExample";

      await expect(
        masterclassLab
          .connect(instructor)
          .issueCertificate(0, student2.address, tokenURI)
      ).to.be.revertedWith("Student is not enrolled in this masterclass");
    });

    it("Should fail if not instructor", async function () {
      const tokenURI = "ipfs://QmExample";

      await expect(
        masterclassLab
          .connect(student1)
          .issueCertificate(0, student1.address, tokenURI)
      ).to.be.revertedWith("Only instructor can perform this action");
    });
  });

  describe("Masterclass Deactivation", function () {
    beforeEach(async function () {
      const title = "Solidity Basics";
      const description = "Learn Solidity fundamentals";
      const price = ethers.parseEther("1");
      const maxStudents = 50;
      const startDate = Math.floor(Date.now() / 1000) + 86400;

      await masterclassLab
        .connect(instructor)
        .createMasterclass(title, description, price, maxStudents, startDate);
    });

    it("Should deactivate a masterclass", async function () {
      const tx = await masterclassLab
        .connect(instructor)
        .deactivateMasterclass(0);

      await expect(tx)
        .to.emit(masterclassLab, "MasterclassDeactivated")
        .withArgs(0);
    });

    it("Should fail if not instructor", async function () {
      await expect(
        masterclassLab.connect(student1).deactivateMasterclass(0)
      ).to.be.revertedWith("Only instructor can perform this action");
    });
  });

  describe("Instructor Balance Withdrawal", function () {
    beforeEach(async function () {
      const title = "Solidity Basics";
      const description = "Learn Solidity fundamentals";
      const price = ethers.parseEther("1");
      const maxStudents = 50;
      const startDate = Math.floor(Date.now() / 1000) + 86400;

      await masterclassLab
        .connect(instructor)
        .createMasterclass(title, description, price, maxStudents, startDate);

      await masterclassLab
        .connect(student1)
        .enrollStudent(0, { value: price });
    });

    it("Should withdraw instructor balance", async function () {
      const initialBalance = await ethers.provider.getBalance(
        instructor.address
      );

      const tx = await masterclassLab.connect(instructor).withdrawInstructorBalance();
      const receipt = await tx.wait();
      const gasUsed = receipt!.gasUsed * receipt!.gasPrice;

      const finalBalance = await ethers.provider.getBalance(instructor.address);
      const expectedPayment = ethers.parseEther("0.9");

      expect(finalBalance).to.be.closeTo(
        initialBalance + expectedPayment - gasUsed,
        ethers.parseEther("0.01")
      );
    });

    it("Should fail if no balance to withdraw", async function () {
      await expect(
        masterclassLab.connect(student1).withdrawInstructorBalance()
      ).to.be.revertedWith("No balance to withdraw");
    });
  });

  describe("View Functions", function () {
    beforeEach(async function () {
      const title = "Solidity Basics";
      const description = "Learn Solidity fundamentals";
      const price = ethers.parseEther("1");
      const maxStudents = 50;
      const startDate = Math.floor(Date.now() / 1000) + 86400;

      await masterclassLab
        .connect(instructor)
        .createMasterclass(title, description, price, maxStudents, startDate);

      await masterclassLab
        .connect(student1)
        .enrollStudent(0, { value: price });
    });

    it("Should get masterclass details", async function () {
      const details = await masterclassLab.getMasterclassDetails(0);

      expect(details.title).to.equal("Solidity Basics");
      expect(details.instructor).to.equal(instructor.address);
      expect(details.enrolledStudents).to.equal(1);
      expect(details.active).to.be.true;
    });

    it("Should get student enrollments", async function () {
      const enrollments = await masterclassLab.getStudentEnrollments(
        student1.address
      );

      expect(enrollments.length).to.equal(1);
      expect(enrollments[0]).to.equal(0);
    });
  });
});
